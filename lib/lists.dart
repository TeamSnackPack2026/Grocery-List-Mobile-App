import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Lists extends StatefulWidget {
  final String listId;

  const Lists({super.key, required this.listId});

  @override
  State<Lists> createState() => getInfo();
}

class getInfo extends State<Lists> {
  
  String? listname; // gets the current lists name to display
  List<String> items = []; //get list items
  List<TextEditingController> control = []; //controllers for all the items of the list
  List<String> trusted = []; //list of all trusted users ids
  List<Map<String, String>> trustedUserNames = []; //names of trusted users
  List<String> untrusted = []; //list of all untrusted users ids
  List<Map<String, String>> untrustedUserNames = []; //names of untrusted users
  String? listowner; //id of the list owner
  String? userID; //user id
  List<String> userNames = []; //list of all users names
  StreamSubscription? listener; //the listener for all the important user data

  @override
  void initState(){
    super.initState();
    getListItems(); //call to get items
  }

  Future<void> getUsers() async {
    //clears the lists
    trustedUserNames.clear();
    untrustedUserNames.clear();

    //gets the trusted and untrusted users
    for(int i = 0; i < trusted.length;i++){
      DocumentSnapshot user = await FirebaseFirestore.instance.collection('users').doc(trusted[i]).get();
      trustedUserNames.add({'username': user.get('username'), 'uid': trusted[i], 'email': user.get('email')});
    }

    for(int i = 0; i < untrusted.length;i++){
      DocumentSnapshot user = await FirebaseFirestore.instance.collection('users').doc(untrusted[i]).get();
      untrustedUserNames.add({'username': user.get('username'), 'uid': untrusted[i], 'email': user.get('email')});
    }
  }
   
  void getListItems() async{
  //listener so any changes made to the collection for that list is updated anytime a change is made
  try{
    listener = FirebaseFirestore.instance.collection('lists').doc(widget.listId).snapshots().listen((list){
    setState(() { //updates currently displayed page content with the correct info
        listname = list.get('listname'); //get the lists name
        items = List<String>.from(list.get('items')); //get all list items
        trusted = List<String>.from(list.get('trusted'));
        untrusted = List<String>.from(list.get('untrusted'));
        listowner = list.get('ownerId');
        userID = FirebaseAuth.instance.currentUser?.uid;
        List<String> all = List<String>.from(list.get('memberIds'));

        //kick the user off the page if the active user in the list is removed
        if(!all.contains(userID)){ 
          Navigator.pop(context);
        }

        //remove the controller for removed items
        while(control.length > items.length){
            control.last.dispose();
            control.removeLast();
        }

        //adds controllers for all list items
        while(control.length < items.length){
            control.add(TextEditingController(text: items[control.length]));
        }

        //reload all the text fields from any changes in the db
        if(control.isNotEmpty){ 
          for(int i = 0; i < items.length; i++){
            if(control[i].text != items[i]){
              control[i].text = items[i];
            }
          }
        }
      });    
    });
  }
  catch (e) { //simple error message
      print('Error getting lists: $e');
  }
  }

  //user management pannel
  void manageUsers() async{
    TextEditingController forUsers = TextEditingController(); //controller for managing users
    await getUsers();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Manage Users"),
          content: SizedBox(
            height: 200,
            width: 500,
            child: SingleChildScrollView(
              child: Column(
              children: [
                Text("Add Users"),
                TextField(
                  controller: forUsers,
                  decoration: InputDecoration(
                  hintText: "New User Email",
                  ),
                ),
                SizedBox(height: 5),
                TextButton(
                  onPressed: () async {
                    try{
                      QuerySnapshot user = await FirebaseFirestore.instance
                        .collection('users')
                        .where('email', isEqualTo: forUsers.text)
                        .limit(1)
                        .get(); //gets the user that matches the input user email

                      //if the user exists add them to the list as a new user
                      if(user.docs.isNotEmpty){
                        String newUser = user.docs.first.get('uid');
                        FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'memberIds': FieldValue.arrayUnion([newUser])});
                        FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'untrusted': FieldValue.arrayUnion([newUser])});
                    }
                    }catch (e) {
                      print('Error getting lists: $e');
                    }

                    forUsers.clear(); //clear the text box
                    Navigator.pop(context); //exit out of the pannel
                    forUsers.dispose(); //remove the controller 
                  },
                  child: Text("Add"),
                ),

                SizedBox(height: 5),
                Divider(),
                Text("Trusted Users"),
                ListView.builder( //list builder for all the trusted user to be displayed
                  shrinkWrap: true,
                  itemCount: trustedUserNames.length,
                  itemBuilder: (context, index) {
                    return Card(
                      child: ListTile(
                        title: Text(trustedUserNames[index]['username']! + " | " + trustedUserNames[index]['email']!),
                        trailing:
                         IconButton(
                          icon: const Icon(Icons.remove),
                          color: Colors.red,
                          onPressed: () {
                            if(listowner != trustedUserNames[index]['uid']!){ //dont allow owner to be removed
                              String remove = trustedUserNames[index]['uid']!;
                              try{
                                //update member list and trusted list to remove the selected user
                                FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'trusted': FieldValue.arrayRemove([remove])});
                                FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'memberIds': FieldValue.arrayRemove([remove])});
                              }
                              catch (e) {
                                print('Error getting lists: $e');
                              }
                              Navigator.pop(context);
                              forUsers.dispose();
                            }
                          },
                        ),
                        onTap:() async{
                          String swapUser = trustedUserNames[index]['uid']!;
                          try{
                            //update the lists to have the trusted user to be in the untrusted list 
                            FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'untrusted': FieldValue.arrayUnion([swapUser])});
                            FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'trusted': FieldValue.arrayRemove([swapUser])});
                          }
                          catch (e) {
                            print('Error getting lists: $e');
                          }
                          Navigator.pop(context); //exit out of the pannel
                          forUsers.dispose(); //remove the controller
                        },
                      ),
                    );
                  },
                ),

                SizedBox(height: 5),
                Divider(),
                Text("Untrusted Users"),
                ListView.builder( //builder for all untrusted user
                  shrinkWrap: true,
                  itemCount: untrustedUserNames.length,
                  itemBuilder: (context, index) { 
                    return Card(
                      child: ListTile(
                        title: Text(untrustedUserNames[index]['username']! + " | " + untrustedUserNames[index]['email']!),
                        trailing: 
                          IconButton(
                          icon: const Icon(Icons.remove),
                          color: Colors.red,
                          onPressed: () {
                            if(listowner != untrustedUserNames[index]['uid']!){ //dont allow owner to be removed
                              String remove = untrustedUserNames[index]['uid']!; 
                              try{
                                //remove the selected user from the member and untrusted list
                                FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'untrusted': FieldValue.arrayRemove([remove])});
                                FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'memberIds': FieldValue.arrayRemove([remove])});
                              }
                              catch (e) {
                                print('Error getting lists: $e');
                              }
                              Navigator.pop(context); //exit out of pannel
                              forUsers.dispose(); //remove controller
                            }
                          },
                        ),
                        onTap:() async{
                          String swapUser = untrustedUserNames[index]['uid']!;
                          try{
                            //swap selected user to the trusted array 
                            FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'trusted': FieldValue.arrayUnion([swapUser])});
                            FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'untrusted': FieldValue.arrayRemove([swapUser])});
                          }
                          catch (e) {
                            print('Error getting lists: $e');
                          }
                          Navigator.pop(context); //exit out of pannel
                          forUsers.dispose(); //remove controller
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          )
        );
      },
    );
  }

  @override
  void dispose(){ //when we leave
    for(int i = 0; i < control.length; i++){
      control[i].dispose(); //removel all active controllers
    }
    listener?.cancel(); //end the listener
    super.dispose(); 
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(listname??  "temp"), //text will update with proper list name when setState is called
        actions: [  
          if(listowner == FirebaseAuth.instance.currentUser?.uid) //hide management if not owner
          IconButton(
            icon: Icon(Icons.person),
            onPressed: (){
              manageUsers(); //open management pannel
            },
          ),
        ],
      ),
      body: 
      Column(
        children: [
          Expanded(
            child: ListView.builder( //only builds all items in the lists content currently now editing functions
              itemCount: items.length, //the amount of list items 
              itemBuilder: (context, index) { 
                return ListTile(
                  title: TextField(
                    readOnly: untrusted.contains(FirebaseAuth.instance.currentUser?.uid), //only can read if untrusted
                    controller: control[index],
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Item ' + (index + 1).toString(),
                    ),
                    onChanged: (input){
                      items[index] = input;
                    },
                    onTapOutside:(event) async{ //set to on complete or remove this event ident for phone use
                      await FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'items': items});
                    },
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.remove),
                    color: Colors.red,
                    onPressed: () async {
                      if(trusted.contains(FirebaseAuth.instance.currentUser?.uid)){ //can only remove items if they are trusted
                        items.removeAt(index); //remove item at index
                        await FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'items': items}); //update the db
                      }
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: IconButton.filled(
        style: IconButton.styleFrom(
          backgroundColor: Colors.white
        ),
        icon: Icon(Icons.add),
        color: Colors.green,
        onPressed: () async{
          if(trusted.contains(FirebaseAuth.instance.currentUser?.uid)){ //only add if user is trusted
            items.add(''); //add empty item
            try{
              await FirebaseFirestore.instance.collection('lists').doc(widget.listId).update({'items': items}); //update list over new empty item
            }
            catch (e) {
              print('Error getting lists: $e');
            }
          }
        },
      ),
      floatingActionButtonLocation: 
      FloatingActionButtonLocation.centerFloat, //have button be in the center
    );
  }
}
