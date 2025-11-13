import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ecommerce_app/screens/auth_wrapper.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';

// --- COLOR PALETTE ---
const Color kRichBlack = Color(0xFF1D1F24);
const Color kBrown = Color(0xFF2BB6AB);
const Color kLightBrown = Color(0xFFD2A58C);
const Color kOffWhite = Color(0xFFF8F4F0);
// --- END OF COLOR PALETTE ---

Future<void> main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // 4. --- THIS IS THE FIX ---
  // We manually create the CartProvider instance *before* runApp
  final cartProvider = CartProvider();

  // 5. We call our new initialize method *before* runApp
  cartProvider.initializeAuthListener();

  // 7. This is the NEW code for runApp
  runApp(
    // 8. We use ChangeNotifierProvider.value
    ChangeNotifierProvider.value(
      value: cartProvider, // 9. We provide the instance we already created
      child: const MyApp(),
    ),
  );

  // 10. Remove splash screen (Unchanged)
  FlutterNativeSplash.remove();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'eCommerce App',
      theme: ThemeData(
          // 2. Set the main color scheme
          colorScheme: ColorScheme.fromSeed(
            seedColor: kBrown, // Our new primary color
            brightness: Brightness.light,
            primary: kBrown,
            onPrimary: Colors.white,
            secondary: kLightBrown,
            background: kLightBrown, // Our new app background
          ),
          useMaterial3: true,

          // 3. Set the background color for all screens
          scaffoldBackgroundColor: kOffWhite,

          // 4. --- (FIX) APPLY THE GOOGLE FONT ---
          // This applies "Lato" to all text in the app
          textTheme: GoogleFonts.latoTextTheme(
            Theme.of(context).textTheme,
          ),

          // 5. --- (FIX) GLOBAL BUTTON STYLE ---
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: kBrown, // Use our new brown
              foregroundColor: Colors.white, // Text color
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12), // Rounded corners
              ),
            ),
          ),

          // 6. --- (FIX) GLOBAL TEXT FIELD STYLE ---
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[400]!),
            ),
            labelStyle: TextStyle(color: kBrown.withOpacity(0.8)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kBrown, width: 2.0),
            ),
          ),

          // 7. --- (FIX) GLOBAL CARD STYLE ---
          cardTheme: CardThemeData(
            elevation: 1, // A softer shadow
            color: Colors.white24,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            // 8. This ensures the images inside the card are rounded
            clipBehavior: Clip.antiAlias,
          ),

          // 9. --- (NEW) GLOBAL APPBAR STYLE ---
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.black12,
            foregroundColor: kRichBlack, // Black icons and text
            elevation: 0, // No shadow, modern look
            centerTitle: true,
          ),
        ),
        // --- END OF NEW THEME ---

        home: const AuthWrapper(),
      );
    }
}
