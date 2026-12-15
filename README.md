# mycaseusa

## IMPORTANT -- USCIS sandbox receipt numbers for testing adding cases. API only accessible between 4 AM and 5 PM.
EAC9999103403, EAC9999103404, EAC9999103405, EAC9999103410, EAC9999103411, EAC9999103416, EAC9999103419, LIN9999106498, LIN9999106499, LIN9999106504, LIN9999106505, LIN9999106506,  SRC9999102777, SRC9999102778, SRC9999102779, SRC9999102780, SRC9999102781, SRC9999102782, SRC9999102783, SRC9999102784, SRC9999102785, SRC9999102786, SRC9999102787, SRC9999132710, SRC9999132719

## References

Concepts mostly learned and clarified through CSCI 567 lectures and slides.

Other sources:

Flutter documentation: https://docs.flutter.dev/
Dotenv documentation: https://pub.dev/packages/flutter_dotenv
Geolocator documentation: https://pub.dev/packages/geolocator
Geocoding documentation: https://pub.dev/packages/geocoding
Local notifications documentation: https://pub.dev/packages/flutter_local_notifications
Url launcher documentation: https://pub.dev/packages/url_launcher

Multiple undocumented websites, videos and quick AI inquiries via Google Search AI Overview

Data used in the app is from the USCIS website, USCIS API and immigrationtimes.org

## AI Disclosure

**This project was implemented with assistance of AI tools.**

AI tools were used in the following ways:
- Inquiries regarding best Flutter design practices; responses provided general guidance on design practices, including general case examples
- Inquiries about general usage of flutter packages; responses provided information about features and caveats of packages and general case examples
- Inquiries about best Flutter packages and their tradeoffs; responses provided names of packages and their specific tradeoffs in comparison to one another
- Inquiries about debugging and requests to proof-read; responses provided found bugs with provided reasoning and potential fixes with tradeoffs, proof-reading requests yielded mentions of poor design practices or potential bugs
- Inquiries about API usage and setup; responses provided detailed explanations of how to use the USCIS API with general examples
- Inquiries requesting help with finding needed dataset for processing times data; responses provided potential sources for said data and listed them, along with tradeoffs
- Inquiries about parsing data:
    - compiling a dataset that relates field office codenames with ZIP codes based on USCIS' field office listings; response provided zip_offices.csv
    - using USCIS website to find all of the plain-words labels for the non-user-facing form type codes and field office codes from the immigrationtimes.org dataset; response provided is the data stored in detailed_names.dart
- Questions about Android Studio setup, Android build setup with specific questions about the use of .xml files and gradle properties