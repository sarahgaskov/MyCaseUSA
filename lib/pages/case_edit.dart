import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../models/case.dart';
import '../models/process_time.dart';
import '../services/api.dart';
import '../data/detailed_names.dart';
import 'dashboard.dart';

const Map<String, String> titles = {
    'nickname': 'Nickname',
    'category': 'Case Category',
    'office': 'Field Office',
};

class CaseEditPage extends StatefulWidget {
    final Case linkedCase;

    const CaseEditPage({super.key, required this.linkedCase});

    @override
    State<CaseEditPage> createState() => CaseEditPageState();
}

class CaseEditPageState extends State<CaseEditPage> {
    late final linkedCase = widget.linkedCase;
    Map<String, String>? tempPersonal;

    Future<List<ProcessTime>> getTimes() => Api().getProcTimes(linkedCase.form);

    List<ProcessTime>? timeList; // null while loading
    // contains now just time info but also office and category info

    @override
    void initState() {
        super.initState();
        
        loadTimes();
        loadPersonal();
    }

    Future<void> loadPersonal() async {
        final prefs = await SharedPreferences.getInstance();

        final personal = jsonDecode(prefs.getString('personal') ?? '{}');
        final casePersonal = Map<String, String>.from(personal[linkedCase.receipt] ?? {});

        setState(() {
            final newPersonal = DashboardPageState.newCasePersonal();
            newPersonal.addAll(casePersonal);
            tempPersonal = newPersonal;
        });
    }

    Future<void> savePersonal() async {
        final prefs = await SharedPreferences.getInstance();
        final personal = jsonDecode(prefs.getString('personal') ?? '{}');

        //keep matching range so details page can show it
        final match = timeList!.where((t) => t.category == tempPersonal!['category'] && t.office == tempPersonal!['office']);
        
        tempPersonal!['lower'] = match.isEmpty ? '' : match.first.lowerMonths.toString();
        tempPersonal!['upper'] = match.isEmpty ? '' : match.first.upperMonths.toString();

        personal[linkedCase.receipt] = tempPersonal;
        await prefs.setString('personal', jsonEncode(personal));
    }

    bool timesFailed = false;

    Future<void> loadTimes() async {
        try {
            List<ProcessTime> list = await getTimes();
            setState(() {
                timeList = list;
            });
        } catch (e) {
            setState(() {
                timesFailed = true;
            });
        }
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            appBar: AppBar(title: const Text('Edit Case')),
            body: timesFailed ? Center(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                        const Text('Could not load processing times'),
                        TextButton(
                            onPressed: () {
                                setState(() => timesFailed = false);
                                loadTimes();
                            },
                            child: const Text('Retry'),
                        ),
                    ],
                ))
                : timeList == null || tempPersonal == null ? const Center(child: CircularProgressIndicator())
                : Padding(
                    padding: EdgeInsets.all(16.0),

                    child: Form(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,

                        children:[
                            for(final field in titles.keys)
                                Padding(
                                    padding: EdgeInsets.only(bottom: 16.0),

                                    child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                            Text(titles[field] ?? field, style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                            )),

                                            fieldInput(field, timeList!),
                                        ],
                                    ),
                                ),

                            ElevatedButton(
                                onPressed: () async {
                                    await savePersonal();
                                    Navigator.of(context).pop();
                                },
                                child: const Text('Save'),
                            ),
                        ],
                    )),
                ),
        );
    }

    // input for each personal field
    Widget fieldInput(String field, List<ProcessTime> timeList) {

        switch(field) {
            case 'category':
                var categories = <String, String>{};
                for(final time in timeList) {
                    categories[time.category] = categoryNames[time.category] ?? time.category;
                }
                return dropdown('category', categories,
                    (value) => setState(() {
                        tempPersonal!['category'] = value ?? '';
                        tempPersonal!['office'] = ''; // new categiry resets office
                    })
                );
            case 'office':
                final category = tempPersonal!['category']!;

                if (category.isEmpty) {
                    return Text('Pick a category first', style: TextStyle(color: Colors.grey));
                } else {
                    var offices = <String, String>{};
                    for(final time in timeList) {
                        if(time.category == category) {
                            offices[time.office] = officeNames[time.office] ?? time.office;
                        }
                    }

                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            dropdown('office', offices,
                                (value) => setState(() => tempPersonal!['office'] = value ?? '')
                            ),

                            // only for location-based categories (field offices)
                            if (offices.keys.any((office) => !nationalOffices.contains(office)))
                                TextButton.icon(
                                    icon: const Icon(Icons.my_location),
                                    label: const Text('Use my location'),
                                    onPressed: () => officeFromLocation(offices),
                                ),
                        ],
                    );
                }
            default:
                return TextFormField(
                    initialValue: tempPersonal![field],
                    onChanged: (value) => tempPersonal![field] = value.trim(),
                );
        }
        
    }

    // pick the field office for the users zip code
    Future<void> officeFromLocation(Map<String, String> offices) async {
        String office = '';

        try {
            var permission = await Geolocator.checkPermission();
            if (permission == LocationPermission.denied) {
                permission = await Geolocator.requestPermission();
            }
            if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
                throw Exception('location permission denied');
            }

            Position? position;
            try {
                position = await Geolocator.getCurrentPosition(
                    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
                );
            } catch (e) {
                debugPrint('no fresh location ($e), trying last known'); // TODO: remove after testing
                position = await Geolocator.getLastKnownPosition();
            }
            if (position == null) throw Exception('no location available');

            final places = await Geocoding().placemarkFromCoordinates(position.latitude, position.longitude);
            final zip = places.isEmpty ? '' : places.first.postalCode ?? '';
            debugPrint('location: ${position.latitude}, ${position.longitude} -> zip: "$zip"'); // TODO: remove after testing

            // each line is zip,office
            final zipOffices = await rootBundle.loadString('assets/zip_offices.csv');
            for (final line in zipOffices.split('\n')) {
                final cols = line.trim().split(',');
                if (cols.length == 2 && cols[0] == zip) {
                    office = cols[1];
                    break;
                }
            }
        } catch (e) {
            debugPrint('location lookup failed: $e'); // TODO: remove after testing
        }

        if (!mounted) return; // page was closed while waiting

        if (offices.containsKey(office)) {
            setState(() => tempPersonal!['office'] = office);
        } else {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Could not find an office for your location')),
            );
        }
    }


    Widget dropdown(String field, Map<String, String> items, ValueChanged<String?> onChanged) {
        final id = tempPersonal![field]!;

        if (items.isEmpty) {
            return Text('No data for this form', style: TextStyle(color: Colors.grey));
        }

        var dropItems = <DropdownMenuItem<String>>[];
        for(final item in items.entries) {
            dropItems.add(DropdownMenuItem(value: item.key, child: Text(item.value)),);
        }

        return DropdownButtonFormField<String>(
            key: ValueKey('$field-$id'),
            initialValue: items.containsKey(id) ? id : null,
            
            isExpanded: true,

            items: dropItems,

            onChanged: onChanged,
        );
    }
}
