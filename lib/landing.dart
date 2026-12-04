import 'package:flutter/material.dart';
import 'sign-in.dart'; //moves to sign in if button is clicked
import 'sign-up.dart'; //not implemented but if tiy add a navigator to move to the sign-up page we need this

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Landing Page"),
      ),

      body: Center(
        child: Column(
          children: [
            ElevatedButton(
              onPressed: () { //action
                Navigator.push( //moves to the sign in page
                context,
                MaterialPageRoute(
                  builder: (context) => const SignInPage(),
                ),
                );
              },
              child: Text("Sign-in"), //button text
            ),

            SizedBox(height: 30),

            ElevatedButton(
              onPressed: () { //action
                Navigator.push( //moves to the sign in page
                context,
                MaterialPageRoute(
                  builder: (context) => const SignUpPage(),
                ),
                );
              },
              child: Text("Sign-up"), //button text
            ),
          ],
        ),
      ),
    );
  }
}
