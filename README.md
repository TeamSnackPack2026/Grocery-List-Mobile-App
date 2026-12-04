Version description:
 - The version in the main branch of the repository works seamlessly across web and android devices and has all the normal features **except for advertisements**
 - The side version has advertisements however **does not work on anything but emulators**

How to run the code  
 - Download Flutter and Dart Libraries: https://docs.flutter.dev/install https://dart.dev/get-dart
 - Download and unzip files into an IDE   
 - In a terminal run **flutter pub get** this should download all the needed dependencies from the pubsec yaml file  
 - If the above terminal inputs outputs an error about flutter not being the correct version just run **flutter upgrade** and rerun the above command if needed  
 - Run the application with the command **flutter run**  
<br>

Running this in an emulator  
So some small info, to develop/run the app on a specific platform easily via using a emulator, apparently to do so for android you need the Android Studio application
in which can only be done on windows platforms and for ios you can only do it via the ios studio emulator which can only be done on mac so I am just doing it on android currently.  

<br>
Url: https://developer.android.com/studio
<br>  

Once you install the android dev app included is an android emulator, once the emulator is installed if you run/open the emulated android platform and run the flutter
 application it should open in the android view.  

Running on android:
Download the apk file from the releases section of the repository onto the select android device, usual devices prompt for scanning and download accept both, your device should load the project
as an executable app onto your phone automatically after this. 
