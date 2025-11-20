import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/auth_screen.dart';
import '../screens/home_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/note_edit_screen.dart';

class AuthNavigator extends StatelessWidget {
  const AuthNavigator({super.key});

  @override
  Widget build(BuildContext context) {
    try {
      final authProvider = Provider.of<AuthProvider>(context);

      // Show loading indicator while checking auth status
      if (authProvider.loading) {
        return const MaterialApp(
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      }

      // Build MaterialApp with a simple `home` and perform initial navigation
      // after the first frame. This avoids synchronously building routes
      // that might access provider state before it's ready and prevents
      // null-check crashes during route construction.
      return MaterialApp(
        title: 'Notes App',
        theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
        routes: {
          '/auth': (context) => const AuthScreen(),
          '/home': (context) => const HomeScreen(),
          '/notes': (context) => const NotesScreen(),
          '/note_edit': (context) => const NoteEditScreen(),
        },
        home: Builder(
          builder: (context) {
            // Schedule navigation after build completes to avoid sync route builds
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!authProvider.isAuthenticated) {
                Navigator.of(context).pushReplacementNamed('/auth');
              } else {
                Navigator.of(context).pushReplacementNamed('/home');
              }
            });

            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          },
        ),
      );
    } catch (e, st) {
      // Log and show a safe error UI instead of letting the exception bubble.
      debugPrint('AuthNavigator build error: $e');
      debugPrint('$st');
      return MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('App Error')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'An error occurred while starting the app:\n${e.toString()}',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }
  }
}
