import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'lists.dart';
import 'dart:async';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => getLists();
}

class getLists extends State<Home>{

  //stores all the lists the current user is a member of
  List<QueryDocumentSnapshot> userLists = [];

  StreamSubscription? listener; //the listener for all the important user data

  //used so the page knows if its still waiting on firestore
  bool loading = true;

  //banner ad
  BannerAd? _bannerAd;

  //used so that the ad is only displayed after it is done loading
  bool _isBannerAdLoaded = false;

  @override
  void initState(){
    super.initState();
    lists(); //Use lists function
    loadBannerAd(); //load the banner ad
  }

  //loads the Google banner ad
  void loadBannerAd() {

    _bannerAd = BannerAd(

      //Google's Android test banner ID
      adUnitId:
          'ca-app-pub-3940256099942544/9214589741',

      size: AdSize.banner,

      request: const AdRequest(),

      listener: BannerAdListener(

        //called when the ad loads successfully
        onAdLoaded: (Ad ad) {

          if (!mounted) {
            ad.dispose();
            return;
          }

          setState(() {
            _isBannerAdLoaded = true;
          });
        },

        //called if the ad fails to load
        onAdFailedToLoad:
            (Ad ad, LoadAdError error) {

          debugPrint(
            'Banner ad failed to load: $error',
          );

          ad.dispose();

          if (mounted) {
            setState(() {
              _isBannerAdLoaded = false;
              _bannerAd = null;
            });
          }
        },
      ),
    );

    // Start loading the advertisement
    _bannerAd!.load();
  }

  Future<void> lists() async {
    try {
      User? user = FirebaseAuth.instance.currentUser; //get user from instance
      String? uid = user?.uid; //get id from user instance

      //if there isnt a current user dont try to search firestore
      if (uid == null) {
        setState(() {
          loading = false;
        });
        return;
      }

      listener = FirebaseFirestore.instance
        .collection('lists')
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .listen((list){

          //stores all the lists instead of only getting the first one
      setState(() {
        userLists = list.docs;
        loading = false;
      });
    });
    } catch (e) {
      print('Error getting lists: $e');

      setState(() {
        loading = false;
      });
    }
  }

  //creates a new list with the name the user entered
  Future<void> addList(String listName) async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      String? uid = user?.uid;

      if (uid == null) {
        return;
      }

      //make a new list using the same fields already used in firestore
      DocumentReference list = await FirebaseFirestore.instance
          .collection('lists')
          .add({
        'items': [],
        'listname': listName,
        'memberIds': [uid],
        'ownerId': uid,
        'trusted': [uid],
        'untrusted': []
      });

      

      lists(); //reload the page so the new list shows up

    } catch (e) {
      print('Error adding list: $e');
    }
  }

  //deletes whichever list was selected
  Future<void> removeList(String listID) async {
    try {
      String? owner;
      String? user = FirebaseAuth.instance.currentUser?.uid; 
      for(var list in userLists){
        if(list.id == listID){
          owner = list.get('ownerId');
        }
      }

      if(user == owner){
        await FirebaseFirestore.instance
          .collection('lists')
          .doc(listID)
          .delete();
      }else{
        await FirebaseFirestore.instance
          .collection('lists')
          .doc(listID)
          .update({
            'memberIds' : FieldValue.arrayRemove([user]),
            'trusted' : FieldValue.arrayRemove([user]),
            'untrusted' : FieldValue.arrayRemove([user])
          });
      }

      lists(); //reload the lists after one is removed

    } catch (e) {
      print('Error removing list: $e');
    }
  }

  //changes the name of whichever list was selected
  Future<void> renameList(String listID, String newName) async {
    try {
      await FirebaseFirestore.instance
          .collection('lists')
          .doc(listID)
          .update({
        'listname': newName
      });

      lists(); //reload so the new name shows on the page

    } catch (e) {
      print('Error renaming list: $e');
    }
  }

  //opens whichever list the user selected and sends that lists id
  void openList(String listID) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Lists(listId: listID),
      ),
    );
  }

  //opens a small box for the user to type the new lists name
  void showAddList() {
    TextEditingController nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Create List"),
          content: TextField(
            controller: nameController,
            decoration: InputDecoration(
              hintText: "List Name",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  addList(nameController.text);
                  Navigator.pop(context);
                }
              },
              child: Text("Create"),
            ),
          ],
        );
      },
    );
  }

  //opens a small box with the current name so the user can change it
  void showRenameList(String listID, String currentName) {
    TextEditingController nameController =
    TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Rename List"),
          content: TextField(
            controller: nameController,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  renameList(listID, nameController.text);
                  Navigator.pop(context);
                }
              },
              child: Text("Save"),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {

    //remove the ad from memory when the home page is closed
    _bannerAd?.dispose();

    super.dispose();
  }

  @override //Actual Page Content
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Home Page"),
      ),

      //show loading circle while we wait for firestore
      body: loading
          ? Center(
        child: CircularProgressIndicator(),
      )

      //if the user isnt in any lists show this instead
          : userLists.isEmpty
          ? Center(
        child: Text("No grocery lists found"),
      )

      //This builds one item on the page for every list firestore returned
          : ListView.builder(
        itemCount: userLists.length,
        itemBuilder: (context, index) {

          //gets the list document at the current index
          QueryDocumentSnapshot document = userLists[index];

          //gets the fields stored inside that firestore document
          Map<String, dynamic> data =
          document.data() as Map<String, dynamic>;

          //this'll get the lists name, if somehow it doesnt have one use unnamed
          String listName =
              data['listname'] ?? "Unnamed List";

          return Card(
            child: ListTile(
              title: Text(listName),

              //when clicked it'll send this specific firestore document id
              onTap: () {
                openList(document.id);
              },

              //buttons for renaming or removing the list
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.edit),
                    onPressed: () {
                      showRenameList(document.id, listName);
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.delete),
                    onPressed: () {
                      removeList(document.id);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),

      //display the test banner at the bottom after it has successfully loaded
      bottomNavigationBar:
          _isBannerAdLoaded &&
                  _bannerAd != null
              ? SafeArea(
                  child: SizedBox(

                    height:
                        _bannerAd!
                            .size
                            .height
                            .toDouble(),

                    width:
                        double.infinity,

                    child: Center(
                      child: SizedBox(

                        width:
                            _bannerAd!
                                .size
                                .width
                                .toDouble(),

                        height:
                            _bannerAd!
                                .size
                                .height
                                .toDouble(),

                        child: AdWidget(
                          ad:
                              _bannerAd!,
                        ),
                      ),
                    ),
                  ),
                )
              : null,

      //button used to make a new list
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showAddList();
        },
        child: Icon(Icons.add),
      ),
    );
  }
}
