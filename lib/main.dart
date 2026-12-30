import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await loadCartAndWishlist();
  } catch (e) {
    debugPrint('Cart and wishlist startup error: $e');
  }

  try {
    await loadAddresses();
  } catch (e) {
    debugPrint('Address startup error: $e');
  }

  try {
    await loadOrderHistory();
  } catch (e) {
    debugPrint('Order history startup error: $e');
  }

  try {
    await loadReturnExchangeRequests();
  } catch (e) {
    debugPrint('Return/exchange startup error: $e');
  }

  runApp(const AsoraApp());
}

// ==========================================
// ASORA APP COLORS
// ==========================================

const Color mocha = Color(0xFF2E1C0B);
const Color vanilla = Color(0xFFB49679);
const Color pink = Color(0xFF4F2E1B);
const Color darkText = Color(0xFF2E1C0B);
const Color lightBrown = Color(0xFF835E41);

// ==========================================
// ASORA APP
// ==========================================

class AsoraApp extends StatelessWidget {
  const AsoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ASORA',

      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: vanilla,

        colorScheme: ColorScheme.fromSeed(
          seedColor: mocha,
          primary: mocha,
          secondary: pink,
          surface: vanilla,
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: vanilla,
          foregroundColor: darkText,
          elevation: 0,
        ),
        // ROUNDED BUTTONS
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: mocha,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        // ROUNDED INPUT FIELDS
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFE8D5C0),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: lightBrown),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: mocha),
          ),
        ),
        fontFamily: 'Roboto',
      ),

      home: const SplashScreen(),
    );
  }
}
// ==========================================
// ASORA SPLASH SCREEN
// ==========================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();

    Future.delayed(const Duration(seconds: 4), () async {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              isLoggedIn ? const HomeScreen() : const OnboardingScreen(),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Image.asset(
              'assets/images/asora_splash.jpg',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
        ),
      ),
    );
  }
}
// ==========================================
// PRODUCT MODEL
// ==========================================

class Product {
  final int id;
  final String name;
  final String category;
  final String subcategory;
  final String description;
  final double price;
  final String image;
  final bool isNew;
  final bool isAvailable;
  final int stock;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    this.subcategory = '',
    required this.description,
    required this.price,
    required this.image,
    this.isNew = false,
    this.isAvailable = true,
    this.stock = 10,
  });
}

// ==========================================
// CART ITEM MODEL
// ==========================================

class CartItem {
  final Product product;
  int quantity;
  final double priceAtAddition;
  final String size;

  CartItem({
    required this.product,
    this.quantity = 1,
    double? priceAtAddition,
    this.size = '',
  }) : priceAtAddition = priceAtAddition ?? product.price;
}

// ==========================================
// CATEGORY MODEL
// ==========================================

class Category {
  final String name;
  final String image;

  const Category({required this.name, required this.image});
}

// ==========================================
// APP DATA
// ==========================================

List<CartItem> cartItems = [];

Set<int> wishlistIds = {};

Future<void> saveCartAndWishlist() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    final cartData = cartItems.map((item) {
      return {
        'productId': item.product.id,
        'quantity': item.quantity,
        'size': item.size,
        'priceAtAddition': item.priceAtAddition,
      };
    }).toList();

    await prefs.setString('cartItems', jsonEncode(cartData));
    await prefs.setString('wishlistIds', jsonEncode(wishlistIds.toList()));
  } catch (e) {
    debugPrint('Cart and wishlist saving failed: $e');
  }
}

Future<void> loadCartAndWishlist() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    final savedCart = prefs.getString('cartItems');
    final savedWishlist = prefs.getString('wishlistIds');

    if (savedCart != null) {
      try {
        final List<dynamic> cartData = jsonDecode(savedCart);
        cartItems.clear();

        for (final item in cartData) {
          final data = Map<String, dynamic>.from(item);
          final productId = data['productId'];
          final quantity = (data['quantity'] as num).toInt();

          final matchingProducts = products.where((p) => p.id == productId);

          if (matchingProducts.isNotEmpty && quantity > 0) {
            cartItems.add(
              CartItem(
                product: matchingProducts.first,
                quantity: quantity,
                size: data['size'] ?? '',
                priceAtAddition: (data['priceAtAddition'] as num?)?.toDouble(),
              ),
            );
          }
        }
      } catch (e) {
        cartItems.clear();
        await prefs.remove('cartItems');
        debugPrint('Cart loading failed: $e');
      }
    }

    if (savedWishlist != null) {
      try {
        final List<dynamic> wishlistData = jsonDecode(savedWishlist);
        wishlistIds = wishlistData
            .whereType<num>()
            .map((id) => id.toInt())
            .toSet();
      } catch (e) {
        wishlistIds.clear();
        await prefs.remove('wishlistIds');
        debugPrint('Wishlist loading failed: $e');
      }
    }
  } catch (e) {
    debugPrint('Cart and wishlist startup loading failed: $e');
  }
}

// ==========================================
// ASORA PRODUCT CATEGORIES
// ==========================================

const List<Category> categories = [
  Category(
    name: 'Ethnic wear',
    image: 'assets/images/categories/ethnic_wear.jpeg',
  ),
  Category(
    name: 'Western wear',
    image: 'assets/images/categories/western_wear.jpeg',
  ),
  Category(
    name: 'Winter wear',
    image: 'assets/images/categories/winter_wear.jpeg',
  ),
  Category(name: 'Footwear', image: 'assets/images/categories/footwear.jpeg'),
  Category(
    name: 'Accessories',
    image: 'assets/images/categories/accessories.jpeg',
  ),
  Category(name: 'Jewellery', image: 'assets/images/categories/jewellery.jpeg'),
  Category(
    name: 'Beauty & personal care',
    image: 'assets/images/categories/beauty_personal_care.jpeg',
  ),
  Category(
    name: 'Activewear',
    image: 'assets/images/categories/activewear.jpeg',
  ),
];
// ASORA SUBCATEGORIES

const Map<String, List<String>> subcategories = {
  'Ethnic wear': ['Sarees', 'Kurtis', 'Suits', 'Lehengas'],
  'Western wear': ['Dresses', 'Tops', 'Jeans', 'Trousers'],
  'Winter wear': ['Jackets', 'Sweaters', 'Cardigans'],
  'Footwear': ['Heels', 'Flats', 'Sneakers', 'Sandals'],
  'Accessories': ['Handbags', 'Watches', 'Sunglasses'],
  'Jewellery': ['Earrings', 'Necklaces', 'Bracelets'],
  'Beauty & personal care': ['Makeup', 'Skincare', 'Haircare'],
  'Activewear': ['Gym wear', 'Yoga wear'],
};

const List<Product> products = [
  Product(
    id: 1,
    name: 'Saree',
    category: 'Ethnic wear',
    subcategory: 'Sarees',
    description: 'Elegant traditional saree for special occasions.',
    price: 3499,
    image: 'assets/images/products/ethnic_wear/Sarees/saree_1.jpeg',
  ),
  Product(
    id: 2,
    name: 'Kurti',
    category: 'Ethnic wear',
    subcategory: 'Kurtis',
    description: 'Beautiful everyday ethnic kurti.',
    price: 1200,
    image: 'assets/images/products/ethnic_wear/Kurtis/kurti_1.jpeg',
  ),
  Product(
    id: 3,
    name: 'Suit',
    category: 'Ethnic wear',
    subcategory: 'Suits',
    description: 'Elegant traditional suit set.',
    price: 3500,
    image: 'assets/images/products/ethnic_wear/Suits/suit_1.jpeg',
  ),
  Product(
    id: 4,
    name: 'Lehenga',
    category: 'Ethnic wear',
    subcategory: 'Lehengas',
    description: 'Festive lehenga for celebrations.',
    price: 5000,
    image: 'assets/images/products/ethnic_wear/Lehengas/lehenga_1.jpeg',
  ),
  Product(
    id: 5,
    name: 'Organza Saree',
    category: 'Ethnic wear',
    subcategory: 'Sarees',
    description: 'Graceful organza saree.',
    price: 4500,
    image: 'assets/images/products/ethnic_wear/Sarees/saree_2.jpeg',
  ),
  Product(
    id: 6,
    name: 'Long kurti',
    category: 'Ethnic wear',
    subcategory: 'Kurtis',
    description: 'Stylish long kurti.',
    price: 1099,
    image: 'assets/images/products/ethnic_wear/Kurtis/kurti_2.jpeg',
  ),
  Product(
    id: 7,
    name: 'Traditional lehenga set',
    category: 'Ethnic wear',
    subcategory: 'Lehengas',
    description: 'traditional lehengas for occasion wear.',
    price: 3000,
    image: 'assets/images/products/ethnic_wear/Lehengas/lehenga_2.jpeg',
  ),
  Product(
    id: 8,
    name: 'Maxi Dress',
    category: 'Western wear',
    subcategory: 'Dresses',
    description: 'Elegant maxi dress for everyday and special occasions.',
    price: 1999,
    image: 'assets/images/products/western_wear/Dresses/dress_2.jpeg',
  ),
  Product(
    id: 9,
    name: 'Tops',
    category: 'Western wear',
    subcategory: 'Tops',
    description: 'Trendy top for casual styling.',
    price: 900,
    image: 'assets/images/products/western_wear/Tops/top_1.jpeg',
  ),
  Product(
    id: 10,
    name: 'Denim Tops',
    category: 'Western wear',
    subcategory: 'Tops',
    description: 'Classic denim tops.',
    price: 1400,
    image: 'assets/images/products/western_wear/Tops/top_2.jpeg',
  ),
  Product(
    id: 11,
    name: 'Trousers',
    category: 'Western wear',
    subcategory: 'Trousers',
    description: 'Smart and comfortable trousers.',
    price: 1200,
    image: 'assets/images/products/western_wear/Trousers/trouser_1.jpeg',
  ),
  Product(
    id: 12,
    name: 'Jeans',
    category: 'Western wear',
    subcategory: 'Jeans',
    description: 'Comfortable casual jeans.',
    price: 1499,
    image: 'assets/images/products/western_wear/Jeans/jeans_1.jpeg',
  ),
  Product(
    id: 13,
    name: 'Gown',
    category: 'Western wear',
    subcategory: 'Dresses',
    description: 'Beautiful occasion wear gown.',
    price: 4499,
    image: 'assets/images/products/western_wear/Dresses/dress_1.jpeg',
  ),
  Product(
    id: 14,
    name: 'Straight jeans',
    category: 'Western wear',
    subcategory: 'Jeans',
    description: 'Stylish straight jeans.',
    price: 1300,
    image: 'assets/images/products/western_wear/Jeans/jeans_2.jpeg',
  ),
  Product(
    id: 15,
    name: 'Winter Sweaters',
    category: 'Winter wear',
    subcategory: 'Sweaters',
    description: 'Stylish wool sweaters.',
    price: 1099,
    image: 'assets/images/products/winter_wear/Sweaters/sweater_3.jpeg',
  ),
  Product(
    id: 16,
    name: 'Sweater',
    category: 'Winter wear',
    subcategory: 'Sweaters',
    description: 'Warm and comfortable sweater.',
    price: 1299,
    image: 'assets/images/products/winter_wear/Sweaters/sweater_2.jpeg',
  ),
  Product(
    id: 17,
    name: 'Turtleneck Sweater',
    category: 'Winter wear',
    subcategory: 'Sweaters',
    description: 'Casual cozy turtleneck sweater.',
    price: 1499,
    image: 'assets/images/products/winter_wear/Sweaters/sweater_1.jpeg',
  ),
  Product(
    id: 18,
    name: 'Cardigan',
    category: 'Winter wear',
    subcategory: 'Cardigans',
    description: 'Soft and elegant cardigan.',
    price: 1199,
    image: 'assets/images/products/winter_wear/Cardigans/cardigan_2.jpeg',
  ),
  Product(
    id: 19,
    name: 'Puffer Jackets',
    category: 'Winter wear',
    subcategory: 'Jackets',
    description: 'Warm padded jacket for winter.',
    price: 2199,
    image: 'assets/images/products/winter_wear/Jackets/jacket_1.jpeg',
  ),
  Product(
    id: 20,
    name: 'classic Cardigan',
    category: 'Winter wear',
    subcategory: 'Cardigans',
    description: 'Soft and graceful winter classic cardigan.',
    price: 1799,
    image: 'assets/images/products/winter_wear/Cardigans/cardigan_1.jpeg',
  ),
  Product(
    id: 21,
    name: 'leather Winter Jackets',
    category: 'Winter wear',
    subcategory: 'Jackets',
    description: 'Classic long winter overcoat.',
    price: 2000,
    image: 'assets/images/products/winter_wear/Jackets/jacket_3.jpeg',
  ),
  Product(
    id: 22,
    name: 'Jackets',
    category: 'Winter wear',
    subcategory: 'Jackets',
    description: 'Smart and stylish blazer dress.',
    price: 1500,
    image: 'assets/images/products/winter_wear/Jackets/jacket_2.jpeg',
  ),
  Product(
    id: 23,
    name: 'Heels',
    category: 'Footwear',
    subcategory: 'Heels',
    description: 'Elegant heels for a stylish look.',
    price: 1299,
    image: 'assets/images/products/footwear/Heels/heel_1.jpeg',
  ),
  Product(
    id: 24,
    name: 'Flats',
    category: 'Footwear',
    subcategory: 'Flats',
    description: 'Comfortable everyday flats.',
    price: 999,
    image: 'assets/images/products/footwear/Flats/flat_3.jpeg',
  ),
  Product(
    id: 25,
    name: 'Sneakers',
    category: 'Footwear',
    subcategory: 'Sneakers',
    description: 'Trendy casual sneakers.',
    price: 1499,
    image: 'assets/images/products/footwear/Sneakers/sneaker_1.jpeg',
  ),
  Product(
    id: 26,
    name: 'Sandals',
    category: 'Footwear',
    subcategory: 'Sandals',
    description: 'Stylish comfortable sandals.',
    price: 799,
    image: 'assets/images/products/footwear/Sandals/sandal_2.jpeg',
  ),
  Product(
    id: 27,
    name: 'Wedges Heels',
    category: 'Footwear',
    subcategory: 'Heels',
    description: 'Classic Wedges Heels everyday wear.',
    price: 1999,
    image: 'assets/images/products/footwear/Heels/heel_3.jpeg',
  ),
  Product(
    id: 28,
    name: 'Block Heels',
    category: 'Footwear',
    subcategory: 'Heels',
    description: 'Fashionable Block Heels.',
    price: 1999,
    image: 'assets/images/products/footwear/Heels/heel_2.jpeg',
  ),
  Product(
    id: 29,
    name: 'Open toe Flats',
    category: 'Footwear',
    subcategory: 'Flats',
    description: 'Stylish Open toe Flats.',
    price: 1199,
    image: 'assets/images/products/footwear/Flats/flat_1.jpeg',
  ),
  Product(
    id: 30,
    name: 'Shoes',
    category: 'Footwear',
    subcategory: 'Sneakers',
    description: 'Versatile everyday shoes.',
    price: 1399,
    image: 'assets/images/products/footwear/Sneakers/sneaker_2.jpeg',
  ),
  Product(
    id: 31,
    name: 'Ankle Strap Sandals',
    category: 'Footwear',
    subcategory: 'Sandals',
    description: 'Modern Ankle Strap Sandals.',
    price: 899,
    image: 'assets/images/products/footwear/Sandals/sandal_1.jpeg',
  ),
  Product(
    id: 32,
    name: 'Bellies Flat',
    category: 'Footwear',
    subcategory: 'Flats',
    description: 'Classic ballet flats.',
    price: 799,
    image: 'assets/images/products/footwear/Flats/flat_2.jpeg',
  ),
  Product(
    id: 33,
    name: 'Handbags',
    category: 'Accessories',
    subcategory: 'Handbags',
    description: 'Elegant handbag for everyday styling.',
    price: 1499,
    image: 'assets/images/products/accessories/Handbags/handbag_1.jpeg',
  ),
  Product(
    id: 34,
    name: 'Watch',
    category: 'Accessories',
    subcategory: 'Watches',
    description: 'Classic wristwatch.',
    price: 1999,
    image: 'assets/images/products/accessories/Watches/watch_3.jpeg',
  ),
  Product(
    id: 35,
    name: 'Sunglasses',
    category: 'Accessories',
    subcategory: 'Sunglasses',
    description: 'Stylish sunglasses for everyday wear.',
    price: 899,
    image: 'assets/images/products/accessories/Sunglasses/sunglasses_1.jpeg',
  ),
  Product(
    id: 36,
    name: 'Sling bag',
    category: 'Accessories',
    subcategory: 'Handbags',
    description: 'Classic fashion Sling Bag.',
    price: 1200,
    image: 'assets/images/products/accessories/Handbags/handbag_3.jpeg',
  ),
  Product(
    id: 37,
    name: 'Saddle bag',
    category: 'Accessories',
    subcategory: 'Handbags',
    description: 'Fashionable Saddle bad for a chic look.',
    price: 900,
    image: 'assets/images/products/accessories/Handbags/handbag_2.jpeg',
  ),
  Product(
    id: 38,
    name: 'Smart Watch',
    category: 'Accessories',
    subcategory: 'Watches',
    description: 'Stylish Smart Watch.',
    price: 2200,
    image: 'assets/images/products/accessories/Watches/watch_1.jpeg',
  ),
  Product(
    id: 39,
    name: 'Casual Watch',
    category: 'Accessories',
    subcategory: 'Watches',
    description: 'Elegant Casual watch for special occasions.',
    price: 999,
    image: 'assets/images/products/accessories/Watches/watch_2.jpeg',
  ),
  Product(
    id: 40,
    name: 'Tinted glasses',
    category: 'Accessories',
    subcategory: 'Sunglasses',
    description: 'Everyday and Classic Sunglasses.',
    price: 1800,
    image: 'assets/images/products/accessories/Sunglasses/sunglasses_2.jpeg',
  ),
  Product(
    id: 41,
    name: 'Earrings',
    category: 'Jewellery',
    subcategory: 'Earrings',
    description: 'Elegant earrings for every occasion.',
    price: 999,
    image: 'assets/images/products/jewellery/Earrings/earring_1.jpeg',
  ),
  Product(
    id: 42,
    name: 'Necklace',
    category: 'Jewellery',
    subcategory: 'Necklaces',
    description: 'Beautiful statement necklace.',
    price: 899,
    image: 'assets/images/products/jewellery/Necklaces/necklace_3.jpeg',
  ),
  Product(
    id: 43,
    name: ' Flower Bracelet',
    category: 'Jewellery',
    subcategory: 'Bracelets',
    description: 'Stylish bracelet for daily wear.',
    price: 599,
    image: 'assets/images/products/jewellery/Bracelets/bracelet_3.jpeg',
  ),
  Product(
    id: 44,
    name: 'Beaded Bracelet',
    category: 'Jewellery',
    subcategory: 'Bracelets',
    description: 'Trendy Beaded Bracelet.',
    price: 699,
    image: 'assets/images/products/jewellery/Bracelets/bracelet_2.jpeg',
  ),
  Product(
    id: 45,
    name: 'Slider Bracelet',
    category: 'Jewellery',
    subcategory: 'Bracelets',
    description: 'Classic and Elegent Slider Bracelet.',
    price: 799,
    image: 'assets/images/products/jewellery/Bracelets/bracelet_1.jpeg',
  ),
  Product(
    id: 46,
    name: 'Pendant Necklace',
    category: 'Jewellery',
    subcategory: 'Necklaces',
    description: 'Elegant Pendant Necklace.',
    price: 699,
    image: 'assets/images/products/jewellery/Necklaces/necklace_2.jpeg',
  ),
  Product(
    id: 47,
    name: 'Bid Necklace',
    category: 'Jewellery',
    subcategory: 'Necklaces',
    description: 'Traditional Bid Necklace for Occasion.',
    price: 1699,
    image: 'assets/images/products/jewellery/Necklaces/necklace_1.jpeg',
  ),
  Product(
    id: 48,
    name: 'Jumkha Earring',
    category: 'Jewellery',
    subcategory: 'Earrings',
    description: 'Traditional Jumkha Earring.',
    price: 1299,
    image: 'assets/images/products/jewellery/Earrings/earring_2.jpeg',
  ),
  Product(
    id: 49,
    name: 'Stud Earring',
    category: 'Jewellery',
    subcategory: 'Earrings',
    description: 'Delicate Stud Earring.',
    price: 400,
    image: 'assets/images/products/jewellery/Earrings/earring_3.jpeg',
  ),
  Product(
    id: 50,
    name: 'Conditioner',
    category: 'Beauty & personal care',
    subcategory: 'Haircare',
    description: 'Conditioner for Soft and Manageable hair.',
    price: 699,
    image:
        'assets/images/products/beauty_personal_care/Haircare/haircare_1.jpeg',
  ),
  Product(
    id: 51,
    name: 'Mascara',
    category: 'Beauty & personal care',
    subcategory: 'Makeup',
    description: 'Mascara for defined and fuller-looking lashes.',
    price: 399,
    image: 'assets/images/products/beauty_personal_care/Makeup/makeup_1.jpeg',
  ),
  Product(
    id: 52,
    name: 'Lipstick',
    category: 'Beauty & personal care',
    subcategory: 'Makeup',
    description: 'Beautiful lipstick for everyday makeup.',
    price: 399,
    image: 'assets/images/products/beauty_personal_care/Makeup/makeup_2.jpeg',
  ),
  Product(
    id: 53,
    name: 'Eyeshadow',
    category: 'Beauty & personal care',
    subcategory: 'Makeup',
    description: 'Eyeshadow palette with versatile shades.',
    price: 499,
    image: 'assets/images/products/beauty_personal_care/Makeup/makeup_3.jpeg',
  ),
  Product(
    id: 54,
    name: 'Blush',
    category: 'Beauty & personal care',
    subcategory: 'Makeup',
    description: 'For a natural, everyday flush.',
    price: 199,
    image: 'assets/images/products/beauty_personal_care/Makeup/makeup_4.jpeg',
  ),
  Product(
    id: 55,
    name: 'Foundation',
    category: 'Beauty & personal care',
    subcategory: 'Makeup',
    description: 'Foundation for an even-looking makeup base.',
    price: 699,
    image: 'assets/images/products/beauty_personal_care/Makeup/makeup_5.jpeg',
  ),
  Product(
    id: 56,
    name: 'Face Wash',
    category: 'Beauty & personal care',
    subcategory: 'Skincare',
    description: 'Gentle face wash for daily cleansing.',
    price: 299,
    image:
        'assets/images/products/beauty_personal_care/Skincare/skincare_1.jpeg',
  ),
  Product(
    id: 57,
    name: 'Serum',
    category: 'Beauty & personal care',
    subcategory: 'Skincare',
    description: 'Face serum for daily skincare routine.',
    price: 599,
    image:
        'assets/images/products/beauty_personal_care/Skincare/skincare_2.jpeg',
  ),
  Product(
    id: 58,
    name: 'Moisturizer',
    category: 'Beauty & personal care',
    subcategory: 'Skincare',
    description: 'Daily moisturizer for soft skin.',
    price: 900,
    image:
        'assets/images/products/beauty_personal_care/Skincare/skincare_3.jpeg',
  ),
  Product(
    id: 59,
    name: 'Toner',
    category: 'Beauty & personal care',
    subcategory: 'Skincare',
    description: 'Refreshing facial toner.',
    price: 399,
    image:
        'assets/images/products/beauty_personal_care/Skincare/skincare_4.jpeg',
  ),
  Product(
    id: 60,
    name: 'Sunscreen',
    category: 'Beauty & personal care',
    subcategory: 'Skincare',
    description: 'Daily sunscreen for sun protection.',
    price: 600,
    image:
        'assets/images/products/beauty_personal_care/Skincare/skincare_5.jpeg',
  ),
  Product(
    id: 61,
    name: 'Wooden Comb',
    category: 'Beauty & personal care',
    subcategory: 'Haircare',
    description: 'Wooden Comb for gently detangles hair.',
    price: 299,
    image:
        'assets/images/products/beauty_personal_care/Haircare/haircare_2.jpeg',
  ),
  Product(
    id: 62,
    name: 'Shampoo',
    category: 'Beauty & personal care',
    subcategory: 'Haircare',
    description: 'Shampoo for regular hair cleansing.',
    price: 700,
    image:
        'assets/images/products/beauty_personal_care/Haircare/haircare_3.jpeg',
  ),
  Product(
    id: 63,
    name: 'Hair Mask',
    category: 'Beauty & personal care',
    subcategory: 'Haircare',
    description: 'Nourishing hair mask for hair care.',
    price: 499,
    image:
        'assets/images/products/beauty_personal_care/Haircare/haircare_4.jpeg',
  ),
  Product(
    id: 64,
    name: 'Hair Oil',
    category: 'Beauty & personal care',
    subcategory: 'Haircare',
    description: 'Hair oil for smooth-looking hair.',
    price: 600,
    image:
        'assets/images/products/beauty_personal_care/Haircare/haircare_5.jpeg',
  ),
  Product(
    id: 65,
    name: 'Long-sleeve tops',
    category: 'Activewear',
    subcategory: 'Gym wear',
    description: 'Comfortable and Everyday Active waer.',
    price: 1099,
    image: 'assets/images/products/activewear/Gym wear/gymwear_1.jpeg',
  ),
  Product(
    id: 66,
    name: 'Leggings',
    category: 'Activewear',
    subcategory: 'Gym wear',
    description: 'Stretchable leggings for everyday activities.',
    price: 599,
    image: 'assets/images/products/activewear/Gym wear/gymwear_2.jpeg',
  ),
  Product(
    id: 67,
    name: 'Cropped tops',
    category: 'Activewear',
    subcategory: 'Yoga wear',
    description: 'Trendy cropped tops for active days.',
    price: 999,
    image: 'assets/images/products/activewear/Yoga wear/yogawear_1.jpeg',
  ),
  Product(
    id: 68,
    name: 'Yoga Pants',
    category: 'Activewear',
    subcategory: 'Yoga wear',
    description: 'Comfortable yoga pants for workouts.',
    price: 1299,
    image: 'assets/images/products/activewear/Yoga wear/yogawear_2.jpeg',
  ),
];

// PART 6 - HOME SCREEN

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedCategory = -1;
  int selectedTab = 0;

  List<Product> get filteredProducts {
    if (selectedCategory == -1) {
      return products;
    }

    return products
        .where(
          (product) => product.category == categories[selectedCategory].name,
        )
        .toList();
  }

  Widget productHomeCard(Product product) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(product: product),
          ),
        );
      },
      child: Container(
        width: 145,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFB49679),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                child: Image.asset(
                  product.image,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.image_not_supported, color: mocha);
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${product.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: mocha,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allSubcategories = subcategories.entries
        .expand(
          (entry) => entry.value.map(
            (subcategory) => {
              'category': entry.key,
              'subcategory': subcategory,
            },
          ),
        )
        .toList();
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        backgroundColor: vanilla,
        elevation: 0,
        centerTitle: false,

        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
        ),

        title: const Text(
          'ASORA',
          style: TextStyle(
            color: mocha,
            fontSize: 27,
            fontWeight: FontWeight.bold,
            letterSpacing: 3,
          ),
        ),

        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: mocha),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SearchScreen()),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.favorite_border, color: mocha),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const WishlistScreen()),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.shopping_bag_outlined, color: mocha),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => CartScreen()),
              );
            },
          ),
        ],
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // BANNER
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: mocha,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DISCOVER YOUR STYLE',
                    style: TextStyle(
                      color: vanilla,
                      fontSize: 12,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Elegance in\nEvery Detail',
                    style: TextStyle(
                      color: vanilla,
                      fontSize: 29,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: pink,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'EXPLORE NOW',
                      style: TextStyle(
                        color: darkText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // CATEGORIES
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Shop By Category',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              height: 115,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemBuilder: (context, index) {
                  final category = categories[index];

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CategoryProductsScreen(
                            categoryName: category.name,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 90,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        children: [
                          Container(
                            height: 70,
                            width: 70,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: lightBrown, width: 2),
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                category.image,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.image_not_supported,
                                    color: mocha,
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            category.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(
                              fontSize: 10,
                              color: darkText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Explore Subcategories',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 145,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: allSubcategories.length,
                itemBuilder: (context, index) {
                  final item = allSubcategories[index];
                  final categoryName = item['category']!;
                  final subcategoryName = item['subcategory']!;

                  final matchingProducts = products
                      .where(
                        (product) =>
                            product.category == categoryName &&
                            product.subcategory == subcategoryName,
                      )
                      .toList();

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SubcategoryProductsScreen(
                            categoryName: categoryName,
                            subcategoryName: subcategoryName,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 115,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB49679),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(12),
                              ),
                              child: matchingProducts.isNotEmpty
                                  ? Image.asset(
                                      matchingProducts.first.image,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return const Icon(
                                              Icons.image_not_supported,
                                              color: mocha,
                                            );
                                          },
                                    )
                                  : Container(color: lightBrown),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(7),
                            child: Text(
                              subcategoryName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: darkText,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),
            // NEW ARRIVALS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'New Arrivals',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  Text(
                    '${products.take(4).length} Products',
                    style: const TextStyle(color: mocha, fontSize: 12),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 220,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: products.take(4).length,
                itemBuilder: (context, index) {
                  final product = products[index];

                  return productHomeCard(product);
                },
              ),
            ),

            const SizedBox(height: 25),

            // FEATURED COLLECTION
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Featured Collection',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 220,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: products.skip(4).take(4).length,
                itemBuilder: (context, index) {
                  final product = products[index + 4];

                  return productHomeCard(product);
                },
              ),
            ),

            const SizedBox(height: 15),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFFA66B3F),
        selectedItemColor: const Color(0xFFB49679),
        unselectedItemColor: const Color(0xFFB49679),
        onTap: (index) {
          setState(() {
            selectedTab = index;
          });

          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CategoriesScreen()),
            );
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => CartScreen()),
            );
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const WishlistScreen()),
            );
          } else if (index == 4) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_outlined),
            label: 'Category',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag_outlined),
            label: 'Cart',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border),
            label: 'Favorite',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
//7 - PRODUCT DETAILS SCREEN
// PART 28 - PRODUCT REVIEWS

class ProductReview {
  final String reviewerName;
  final double rating;
  final String comment;

  const ProductReview({
    required this.reviewerName,
    required this.rating,
    required this.comment,
  });
}

const List<ProductReview> sampleReviews = [
  ProductReview(
    reviewerName: 'Aarohi',
    rating: 5,
    comment: 'Beautiful product and lovely quality!',
  ),
  ProductReview(
    reviewerName: 'Meera',
    rating: 4,
    comment: 'Good product. I really liked it.',
  ),
  ProductReview(
    reviewerName: 'Ananya',
    rating: 5,
    comment: 'Amazing design and great experience.',
  ),
];

class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  String selectedSize = '';
  int quantity = 1;

  final List<String> sizes = ['XS', 'S', 'M', 'L', 'XL'];

  bool get isWishlisted => wishlistIds.contains(widget.product.id);

  void addToWishlist() {
    setState(() {
      if (isWishlisted) {
        wishlistIds.remove(widget.product.id);
      } else {
        wishlistIds.add(widget.product.id);
      }
    });

    saveCartAndWishlist();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isWishlisted ? 'Removed from Wishlist' : 'Added to Wishlist',
        ),
      ),
    );
  }

  void addToCart() {
    if (!widget.product.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This product is currently unavailable.')),
      );
      return;
    }

    if (selectedSize.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a size before adding to cart.'),
        ),
      );
      return;
    }
    final int currentCartQuantity = cartItems
        .where((item) => item.product.id == widget.product.id)
        .fold(0, (total, item) => total + item.quantity);

    if (currentCartQuantity + quantity > widget.product.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sorry, available stock limit reached.')),
      );
      return;
    }

    final existingIndex = cartItems.indexWhere(
      (item) =>
          item.product.id == widget.product.id && item.size == selectedSize,
    );

    setState(() {
      if (existingIndex != -1) {
        cartItems[existingIndex].quantity += quantity;
      } else {
        cartItems.add(
          CartItem(
            product: widget.product,
            quantity: quantity,
            size: selectedSize,
          ),
        );
      }
    });

    saveCartAndWishlist();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product added to cart successfully!')),
    );
  }

  List<Product> get completeTheLookProducts {
    String matchingCategory;

    switch (widget.product.category) {
      case 'Ethnic Wear':
        matchingCategory = 'Jewellery';
        break;

      case 'Western Wear':
        matchingCategory = 'Footwear';
        break;

      case 'Winter Wear':
        matchingCategory = 'Accessories';
        break;

      default:
        matchingCategory = 'Accessories';
    }

    return products
        .where(
          (item) =>
              item.category == matchingCategory && item.id != widget.product.id,
        )
        .take(3)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return Scaffold(
      backgroundColor: vanilla,

      appBar: AppBar(
        title: const Text(
          'Product Details',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: addToWishlist,
            icon: Icon(
              isWishlisted ? Icons.favorite : Icons.favorite_border,
              color: pink,
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PRODUCT IMAGE
            Container(
              height: 370,
              width: double.infinity,
              color: Colors.white,
              child: Image.asset(
                product.image,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(
                      Icons.image_not_supported,
                      size: 55,
                      color: mocha,
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // CATEGORY
                  Text(
                    product.category.toUpperCase(),
                    style: const TextStyle(
                      color: mocha,
                      letterSpacing: 2,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // PRODUCT NAME
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // PRICE
                  Text(
                    '₹${product.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: mocha,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Icon(
                        product.isAvailable && product.stock > 0
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: product.isAvailable && product.stock > 0
                            ? Colors.black12
                            : Colors.redAccent,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        product.isAvailable && product.stock > 0
                            ? 'In Stock (${product.stock} available)'
                            : 'Out of Stock',
                        style: TextStyle(
                          color: product.isAvailable && product.stock > 0
                              ? Colors.black12
                              : const Color.fromARGB(255, 201, 25, 12),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const Divider(color: lightBrown),

                  // DESCRIPTION
                  const Text(
                    'Product Description',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    product.description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: darkText,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // SIZE SELECTION
                  const Text(
                    'Select Size',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 10,
                    children: sizes.map((size) {
                      final selected = selectedSize == size;

                      return ChoiceChip(
                        label: Text(size),
                        selected: selected,
                        selectedColor: mocha,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : darkText,
                        ),
                        onSelected: (_) {
                          setState(() {
                            selectedSize = size;
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 22),
                  // CUSTOMER REVIEWS
                  const Divider(color: lightBrown),

                  const Text(
                    'Customer Reviews',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 25),
                      const SizedBox(width: 5),
                      const Text(
                        '4.7 / 5',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: mocha,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '(3 Demo Reviews)',
                        style: TextStyle(color: darkText),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  ...sampleReviews.map((review) {
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            review.reviewerName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: darkText,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 17,
                              ),
                              Text(
                                '${review.rating.toStringAsFixed(1)} / 5',
                                style: const TextStyle(color: mocha),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            review.comment,
                            style: const TextStyle(color: darkText),
                          ),
                        ],
                      ),
                    );
                  }),
                  // COMPLETE THE LOOK
                  const Divider(color: lightBrown),

                  const Text(
                    'Complete the Look',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    height: 190,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: completeTheLookProducts.length,
                      itemBuilder: (context, index) {
                        final item = completeTheLookProducts[index];

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    ProductDetailScreen(product: item),
                              ),
                            );
                          },
                          child: Container(
                            width: 125,
                            margin: const EdgeInsets.only(right: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.asset(
                                    item.image,
                                    height: 125,
                                    width: 125,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        height: 125,
                                        width: 125,
                                        color: Colors.white,
                                        child: const Icon(
                                          Icons.image_not_supported,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: darkText,
                                  ),
                                ),
                                Text(
                                  '₹${item.price.toStringAsFixed(0)}',
                                  style: const TextStyle(color: mocha),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 20),
                  // QUANTITY
                  const Text(
                    'Quantity',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      IconButton(
                        onPressed: quantity > 1
                            ? () {
                                setState(() {
                                  quantity--;
                                });
                              }
                            : null,
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          color: mocha,
                        ),
                      ),

                      Text(
                        '$quantity',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      IconButton(
                        onPressed: quantity < widget.product.stock
                            ? () {
                                setState(() {
                                  quantity++;
                                });
                              }
                            : null,

                        icon: const Icon(
                          Icons.add_circle_outline,
                          color: mocha,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // ADD TO CART
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: addToCart,
                      icon: const Icon(
                        Icons.shopping_bag_outlined,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'ADD TO CART',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: mocha,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // WISHLIST
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: addToWishlist,
                      icon: Icon(
                        isWishlisted ? Icons.favorite : Icons.favorite_border,
                        color: mocha,
                      ),
                      label: const Text(
                        'ADD TO WISHLIST',
                        style: TextStyle(
                          color: mocha,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: mocha),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// PART 8 - WISHLIST SCREEN

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  List<Product> get wishlistProducts {
    return products
        .where((product) => wishlistIds.contains(product.id))
        .toList();
  }

  void removeFromWishlist(Product product) {
    setState(() {
      wishlistIds.remove(product.id);
    });

    saveCartAndWishlist();
  }

  void addToCart(Product product) {
    if (!product.isAvailable || product.stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This product is currently unavailable.')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = wishlistProducts;

    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'My Wishlist',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.favorite_border,
                    size: 75,
                    color: lightBrown,
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'Your Wishlist is Empty',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Save your favourite products here.',
                    style: TextStyle(color: mocha),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: mocha),
                    child: const Text(
                      'Explore Products',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(15),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final product = items[index];

                return Container(
                  margin: const EdgeInsets.only(bottom: 15),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          product.image,
                          height: 110,
                          width: 90,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const SizedBox(
                              height: 110,
                              width: 90,
                              child: Icon(
                                Icons.image_not_supported,
                                color: mocha,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: darkText,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              '₹${product.price.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: mocha,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => addToCart(product),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: mocha,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                              ),
                              child: const Text(
                                'Add to Cart',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          removeFromWishlist(product);
                        },
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
// PART 9 - SHOPPING CART SCREEN

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController couponController = TextEditingController();

  bool couponApplied = false;
  void applyCoupon() {
    final code = couponController.text.trim().toUpperCase();

    setState(() {
      couponApplied = code == 'ASORA10' && subtotal > 0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          couponApplied ? '10% discount applied!' : 'Invalid coupon code!',
        ),
      ),
    );
  }

  double get discount => couponApplied ? subtotal * 0.10 : 0;
  double get subtotal {
    return cartItems.fold(
      0,
      (total, item) => total + (item.product.price * item.quantity),
    );
  }

  double get deliveryCharge {
    return subtotal >= 1999 || subtotal == 0 ? 0 : 99;
  }

  double get total {
    return subtotal + deliveryCharge - discount;
  }

  void increaseQuantity(int index) {
    final item = cartItems[index];

    final int currentProductQuantity = cartItems
        .where((cartItem) => cartItem.product.id == item.product.id)
        .fold(0, (total, cartItem) => total + cartItem.quantity);

    if (currentProductQuantity >= item.product.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sorry, available stock limit reached.')),
      );
      return;
    }

    setState(() {
      cartItems[index].quantity++;
    });

    saveCartAndWishlist();
  }

  void decreaseQuantity(int index) {
    setState(() {
      if (cartItems[index].quantity > 1) {
        cartItems[index].quantity--;
      }
    });

    saveCartAndWishlist();
  }

  void removeItem(int index) {
    setState(() {
      cartItems.removeAt(index);
    });

    saveCartAndWishlist();
  }

  @override
  void dispose() {
    couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'Shopping Cart',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),

      body: cartItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.shopping_bag_outlined,
                    size: 75,
                    color: lightBrown,
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'Your Cart is Empty',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add something you love!',
                    style: TextStyle(color: mocha),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: mocha),
                    child: const Text(
                      'Continue Shopping',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(15),
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      final product = item.product;
                      final bool isUnavailable = !product.isAvailable;
                      final bool priceChanged =
                          product.price != item.priceAtAddition;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 15),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                product.image,
                                height: 115,
                                width: 90,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return const SizedBox(
                                    height: 115,
                                    width: 90,
                                    child: Icon(
                                      Icons.image_not_supported,
                                      color: mocha,
                                    ),
                                  );
                                },
                              ),
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: darkText,
                                    ),
                                  ),

                                  Text(
                                    'Size: ${item.size}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),

                                  const SizedBox(height: 6),

                                  Text(
                                    '₹${product.price.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      color: mocha,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  const SizedBox(height: 8),
                                  if (isUnavailable)
                                    const Text(
                                      'Currently Unavailable',
                                      style: TextStyle(
                                        color: Colors.redAccent,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  if (priceChanged)
                                    const Padding(
                                      padding: EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        'Price has changed. Please review the updated price.',
                                        style: TextStyle(
                                          color: Colors.orange,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),

                                  Row(
                                    children: [
                                      IconButton(
                                        onPressed: () =>
                                            decreaseQuantity(index),
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                          color: mocha,
                                        ),
                                      ),

                                      Text(
                                        '${item.quantity}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),

                                      IconButton(
                                        onPressed: () =>
                                            increaseQuantity(index),
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                          color: mocha,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            IconButton(
                              onPressed: () => removeItem(index),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // PRICE SUMMARY
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal'),
                          Text('₹${subtotal.toStringAsFixed(0)}'),
                        ],
                      ),

                      const SizedBox(height: 10),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Delivery Charge'),
                          Text(
                            deliveryCharge == 0
                                ? 'FREE'
                                : '₹${deliveryCharge.toStringAsFixed(0)}',
                          ),
                        ],
                      ),

                      const Divider(height: 25),
                      // COUPON INPUT FIELD
                      TextField(
                        controller: couponController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Enter Coupon Code',
                          prefixIcon: const Icon(
                            Icons.local_offer_outlined,
                            color: mocha,
                          ),
                          suffixIcon: TextButton(
                            onPressed: applyCoupon,
                            child: const Text(
                              'APPLY',
                              style: TextStyle(
                                color: mocha,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
                      if (couponApplied)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Coupon Discount (10%)',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '-₹${discount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),

                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: darkText,
                            ),
                          ),
                          Text(
                            '₹${total.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: mocha,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () {
                            final unavailableItems = cartItems
                                .where(
                                  (item) =>
                                      !item.product.isAvailable ||
                                      item.product.stock <= 0 ||
                                      item.quantity > item.product.stock,
                                )
                                .toList();

                            if (unavailableItems.isNotEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Some products are currently unavailable. Please remove them from your cart.',
                                  ),
                                ),
                              );
                              return;
                            }

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    CheckoutScreen(discount: discount),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: mocha,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'PROCEED TO CHECKOUT',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
// PART 10 - SEARCH SCREEN

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String searchText = '';

  List<Product> get searchResults {
    if (searchText.trim().isEmpty) {
      return [];
    }

    final query = searchText.trim().toLowerCase();

    return products.where((product) {
      return product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = searchResults;

    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'Search Products',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              onChanged: (value) {
                setState(() {
                  searchText = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search fashion, beauty, accessories...',
                prefixIcon: const Icon(Icons.search, color: mocha),
                suffixIcon: searchText.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          setState(() {
                            searchText = '';
                          });
                        },
                        icon: const Icon(Icons.close),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: searchText.trim().isEmpty
                  ? const Center(
                      child: Text(
                        'Search your favourite products',
                        style: TextStyle(color: mocha, fontSize: 16),
                      ),
                    )
                  : results.isEmpty
                  ? const Center(
                      child: Text(
                        'No products found',
                        style: TextStyle(color: darkText, fontSize: 17),
                      ),
                    )
                  : GridView.builder(
                      itemCount: results.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.68,
                          ),
                      itemBuilder: (context, index) {
                        final product = results[index];

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    ProductDetailScreen(product: product),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(14),
                                    ),
                                    child: Image.asset(
                                      product.image,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return const Center(
                                              child: Icon(
                                                Icons.image_not_supported,
                                                color: mocha,
                                              ),
                                            );
                                          },
                                    ),
                                  ),
                                ),

                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: darkText,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '₹${product.price.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          color: mocha,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
// PART 11 - CATEGORIES SCREEN

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'Shop by Category',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: categories.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.85,
        ),
        itemBuilder: (context, index) {
          final category = categories[index];

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      CategoryProductsScreen(categoryName: category.name),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    category.image,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.image_not_supported,
                        color: mocha,
                        size: 40,
                      );
                    },
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        category.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// CATEGORY SUBCATEGORY SCREEN

class CategoryProductsScreen extends StatelessWidget {
  final String categoryName;

  const CategoryProductsScreen({super.key, required this.categoryName});

  @override
  Widget build(BuildContext context) {
    final categorySubcategories = subcategories[categoryName] ?? [];

    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: Text(
          categoryName,
          style: const TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: categorySubcategories.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.1,
        ),
        itemBuilder: (context, index) {
          final subcategory = categorySubcategories[index];

          final matchingProducts = products
              .where(
                (product) =>
                    product.category == categoryName &&
                    product.subcategory == subcategory,
              )
              .toList();

          final imagePath = matchingProducts.isNotEmpty
              ? matchingProducts.first.image
              : null;

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SubcategoryProductsScreen(
                    categoryName: categoryName,
                    subcategoryName: subcategory,
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imagePath != null)
                    Image.asset(
                      imagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(color: lightBrown);
                      },
                    )
                  else
                    Container(color: lightBrown),

                  Container(color: Colors.black.withOpacity(0.35)),

                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        subcategory,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// SUBCATEGORY PRODUCTS SCREEN

class SubcategoryProductsScreen extends StatelessWidget {
  final String categoryName;
  final String subcategoryName;

  const SubcategoryProductsScreen({
    super.key,
    required this.categoryName,
    required this.subcategoryName,
  });

  @override
  Widget build(BuildContext context) {
    final categoryProducts = products
        .where(
          (product) =>
              product.category == categoryName &&
              product.subcategory == subcategoryName,
        )
        .toList();

    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: Text(
          subcategoryName,
          style: const TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: categoryProducts.isEmpty
          ? const Center(child: Text('Products coming soon'))
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: categoryProducts.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.68,
              ),
              itemBuilder: (context, index) {
                final product = categoryProducts[index];

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ProductDetailScreen(product: product),
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFB49679),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14),
                            ),
                            child: Image.asset(
                              product.image,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: darkText,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '₹${product.price.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: mocha,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
// PART 12 - FILTER AND SORTING SCREEN2

class FilterScreen extends StatefulWidget {
  const FilterScreen({super.key});

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  String selectedCategory = 'All';
  String selectedSort = 'Recommended';
  bool newArrivalsOnly = false;

  final List<String> sortOptions = [
    'Recommended',
    'Price: Low to High',
    'Price: High to Low',
    'Name: A to Z',
  ];

  List<Product> get filteredProducts {
    List<Product> result = List.from(products);

    if (selectedCategory != 'All') {
      result = result
          .where((product) => product.category == selectedCategory)
          .toList();
    }

    if (newArrivalsOnly) {
      result = result.where((product) => product.isNew).toList();
    }

    if (selectedSort == 'Price: Low to High') {
      result.sort((a, b) => a.price.compareTo(b.price));
    } else if (selectedSort == 'Price: High to Low') {
      result.sort((a, b) => b.price.compareTo(a.price));
    } else if (selectedSort == 'Name: A to Z') {
      result.sort((a, b) => a.name.compareTo(b.name));
    }

    return result;
  }

  void clearFilters() {
    setState(() {
      selectedCategory = 'All';
      selectedSort = 'Recommended';
      newArrivalsOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = filteredProducts;

    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'Filter & Sort',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: clearFilters,
            child: const Text('Clear All', style: TextStyle(color: mocha)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'CATEGORY',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: selectedCategory,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            items: [
              const DropdownMenuItem(
                value: 'All',
                child: Text('All Categories'),
              ),
              ...categories.map(
                (category) => DropdownMenuItem(
                  value: category.name,
                  child: Text(category.name),
                ),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  selectedCategory = value;
                });
              }
            },
          ),

          const SizedBox(height: 28),

          const Text(
            'SORT BY',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: selectedSort,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            items: sortOptions.map((option) {
              return DropdownMenuItem(value: option, child: Text(option));
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  selectedSort = value;
                });
              }
            },
          ),

          const SizedBox(height: 22),

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'New Arrivals Only',
              style: TextStyle(color: darkText, fontWeight: FontWeight.w600),
            ),
            activeThumbColor: mocha,
            value: newArrivalsOnly,
            onChanged: (value) {
              setState(() {
                newArrivalsOnly = value;
              });
            },
          ),

          const SizedBox(height: 20),

          Text(
            '${results.length} Products Found',
            style: const TextStyle(
              color: mocha,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 15),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        FilteredProductsScreen(filteredProducts: results),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: mocha,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'APPLY FILTERS',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// FILTERED PRODUCTS SCREEN

class FilteredProductsScreen extends StatelessWidget {
  final List<Product> filteredProducts;

  const FilteredProductsScreen({super.key, required this.filteredProducts});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'Filtered Products',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: filteredProducts.isEmpty
          ? const Center(child: Text('No matching products found'))
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredProducts.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.68,
              ),
              itemBuilder: (context, index) {
                final product = filteredProducts[index];

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ProductDetailScreen(product: product),
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14),
                            ),
                            child: Image.asset(
                              product.image,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return const Center(
                                  child: Icon(
                                    Icons.image_not_supported,
                                    color: mocha,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: darkText,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '₹${product.price.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: mocha,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
// PART 13 - SIZE GUIDE SCREEN

class SizeGuideScreen extends StatelessWidget {
  const SizeGuideScreen({super.key});

  final List<Map<String, String>> sizeData = const [
    {'size': 'XS', 'bust': '32', 'waist': '26', 'hips': '34'},
    {'size': 'S', 'bust': '34', 'waist': '28', 'hips': '36'},
    {'size': 'M', 'bust': '36', 'waist': '30', 'hips': '38'},
    {'size': 'L', 'bust': '38', 'waist': '32', 'hips': '40'},
    {'size': 'XL', 'bust': '40', 'waist': '34', 'hips': '42'},
    {'size': 'XXL', 'bust': '42', 'waist': '36', 'hips': '44'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'Size Guide',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Find Your Perfect Fit',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: mocha,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Use this size chart as a general reference. '
              'Measurements may vary by brand and product.',
              style: TextStyle(color: darkText, fontSize: 14),
            ),

            const SizedBox(height: 24),

            const Text(
              'WOMEN SIZE CHART',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),

            const SizedBox(height: 14),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Table(
                border: TableBorder.all(
                  color: lightBrown,
                  borderRadius: BorderRadius.circular(12),
                ),
                children: [
                  const TableRow(
                    decoration: BoxDecoration(color: lightBrown),
                    children: [
                      _SizeCell('Size', isHeader: true),
                      _SizeCell('Bust', isHeader: true),
                      _SizeCell('Waist', isHeader: true),
                      _SizeCell('Hips', isHeader: true),
                    ],
                  ),

                  ...sizeData.map(
                    (item) => TableRow(
                      children: [
                        _SizeCell(item['size']!),
                        _SizeCell(item['bust']!),
                        _SizeCell(item['waist']!),
                        _SizeCell(item['hips']!),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'All measurements are in inches.',
              style: TextStyle(color: mocha, fontSize: 12),
            ),

            const SizedBox(height: 28),

            const Text(
              'HOW TO MEASURE',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),

            const SizedBox(height: 15),

            _MeasurementInfo(
              icon: Icons.straighten,
              title: 'Bust',
              description: 'Measure around the fullest part of your bust.',
            ),

            _MeasurementInfo(
              icon: Icons.accessibility_new,
              title: 'Waist',
              description: 'Measure around your natural waistline.',
            ),

            _MeasurementInfo(
              icon: Icons.person_outline,
              title: 'Hips',
              description: 'Measure around the fullest part of your hips.',
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFF3E6D8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Size tip: Always check the individual product '
                'size information before placing your order.',
                style: TextStyle(color: darkText, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// SIZE TABLE CELL

class _SizeCell extends StatelessWidget {
  final String value;
  final bool isHeader;

  const _SizeCell(this.value, {this.isHeader = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: darkText,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
    );
  }
}

// MEASUREMENT INFORMATION

class _MeasurementInfo extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _MeasurementInfo({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E6D8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: mocha, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(color: mocha, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// PART 14 - ADDRESS MANAGEMENT SCREEN

class DeliveryAddress {
  String name;
  String phone;
  String house;
  String street;
  String city;
  String state;
  String pinCode;

  DeliveryAddress({
    required this.name,
    required this.phone,
    required this.house,
    required this.street,
    required this.city,
    required this.state,
    required this.pinCode,
  });
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'house': house,
      'street': street,
      'city': city,
      'state': state,
      'pinCode': pinCode,
    };
  }

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) {
    return DeliveryAddress(
      name: json['name'],
      phone: json['phone'],
      house: json['house'],
      street: json['street'],
      city: json['city'],
      state: json['state'],
      pinCode: json['pinCode'],
    );
  }
}

List<DeliveryAddress> savedAddresses = [];

Future<void> saveAddresses() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    final addressData = savedAddresses
        .map((address) => address.toJson())
        .toList();

    await prefs.setString('savedAddresses', jsonEncode(addressData));
  } catch (e) {
    debugPrint('Address saving failed: $e');
  }
}

Future<void> loadAddresses() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString('savedAddresses');

    if (savedData != null) {
      final List<dynamic> addressData = jsonDecode(savedData);

      savedAddresses = addressData.map((item) {
        return DeliveryAddress.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    }
  } catch (e) {
    savedAddresses = [];
    debugPrint('Address loading failed: $e');
  }
}

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  int selectedAddress = -1;

  void openAddressForm({int? index}) {
    final address = index == null ? null : savedAddresses[index];

    final nameController = TextEditingController(text: address?.name ?? '');
    final phoneController = TextEditingController(text: address?.phone ?? '');
    final houseController = TextEditingController(text: address?.house ?? '');
    final streetController = TextEditingController(text: address?.street ?? '');
    final cityController = TextEditingController(text: address?.city ?? '');
    final stateController = TextEditingController(text: address?.state ?? '');
    final pinController = TextEditingController(text: address?.pinCode ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: vanilla,
          title: Text(
            index == null ? 'Add Address' : 'Edit Address',
            style: const TextStyle(color: mocha),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _addressField(nameController, 'Full Name'),
                  _addressField(
                    phoneController,
                    'Phone Number',
                    keyboardType: TextInputType.phone,
                  ),
                  _addressField(houseController, 'House / Flat Number'),
                  _addressField(streetController, 'Street / Area'),
                  _addressField(cityController, 'City'),
                  _addressField(stateController, 'State'),
                  _addressField(
                    pinController,
                    'PIN Code',
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel', style: TextStyle(color: mocha)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: mocha),
              onPressed: () {
                if (nameController.text.trim().isEmpty ||
                    !RegExp(r'^\d{10}$')
                        .hasMatch(phoneController.text.trim()) ||
                    houseController.text.trim().isEmpty ||
                    streetController.text.trim().isEmpty ||
                    cityController.text.trim().isEmpty ||
                    stateController.text.trim().isEmpty ||
                    !RegExp(r'^\d{6}$').hasMatch(pinController.text.trim())) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter valid address details.'),
                    ),
                  );
                  return;
                }

                final newAddress = DeliveryAddress(
                  name: nameController.text.trim(),
                  phone: phoneController.text.trim(),
                  house: houseController.text.trim(),
                  street: streetController.text.trim(),
                  city: cityController.text.trim(),
                  state: stateController.text.trim(),
                  pinCode: pinController.text.trim(),
                );

                setState(() {
                  if (index == null) {
                    savedAddresses.add(newAddress);
                    selectedAddress = savedAddresses.length - 1;
                  } else {
                    savedAddresses[index] = newAddress;
                  }
                });

                saveAddresses();

                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Save Address',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  void deleteAddress(int index) {
    setState(() {
      savedAddresses.removeAt(index);

      if (savedAddresses.isEmpty) {
        selectedAddress = -1;
      } else if (selectedAddress == index) {
        selectedAddress = 0;
      } else if (selectedAddress > index) {
        selectedAddress--;
      }
    });

    saveAddresses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'My Addresses',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: savedAddresses.isEmpty
          ? const Center(
              child: Text(
                'No saved addresses yet.',
                style: TextStyle(color: mocha),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: savedAddresses.length,
              itemBuilder: (context, index) {
                final address = savedAddresses[index];

                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RadioListTile<int>(
                          contentPadding: EdgeInsets.zero,
                          activeColor: mocha,
                          value: index,
                          groupValue: selectedAddress,
                          onChanged: (value) {
                            setState(() {
                              selectedAddress = value!;
                            });
                          },
                          title: Text(
                            address.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: darkText,
                            ),
                          ),
                          subtitle: Text(
                            '${address.house}, ${address.street}, '
                            '${address.city}, ${address.state} - '
                            '${address.pinCode}\nPhone: ${address.phone}',
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () => openAddressForm(index: index),
                              icon: const Icon(Icons.edit, color: mocha),
                              label: const Text(
                                'Edit',
                                style: TextStyle(color: mocha),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => deleteAddress(index),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              label: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: mocha,
        foregroundColor: Colors.white,
        onPressed: () => openAddressForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Address'),
      ),
    );
  }
}

Widget _addressField(
  TextEditingController controller,
  String label, {
  TextInputType keyboardType = TextInputType.text,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: mocha),
        ),
      ),
    ),
  );
}
// PART 15 - CHECKOUT SCREEN

class CheckoutScreen extends StatefulWidget {
  final double discount;
  const CheckoutScreen({super.key, this.discount = 0});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  int selectedAddress = 0;

  double get subtotal {
    return cartItems.fold(
      0,
      (total, item) => total + item.product.price * item.quantity,
    );
  }

  double get deliveryCharge {
    return subtotal >= 1999 ? 0 : 99;
  }

  double get total {
    return subtotal + deliveryCharge - widget.discount;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'Checkout',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: cartItems.isEmpty
          ? const Center(child: Text('Your cart is empty'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'DELIVERY ADDRESS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: darkText,
                  ),
                ),

                const SizedBox(height: 12),

                if (savedAddresses.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'No delivery address added.',
                          style: TextStyle(color: darkText),
                        ),
                        TextButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddressScreen(),
                              ),
                            );
                            setState(() {});
                          },
                          child: const Text(
                            '+ Add Address',
                            style: TextStyle(color: mocha),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...List.generate(savedAddresses.length, (index) {
                    final address = savedAddresses[index];

                    return Card(
                      color: Colors.white,
                      child: RadioListTile<int>(
                        value: index,
                        groupValue: selectedAddress,
                        activeColor: mocha,
                        onChanged: (value) {
                          setState(() {
                            selectedAddress = value!;
                          });
                        },
                        title: Text(
                          address.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),
                        subtitle: Text(
                          '${address.house}, ${address.street}, '
                          '${address.city}, ${address.state} - '
                          '${address.pinCode}\n'
                          'Phone: ${address.phone}',
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 24),

                const Text(
                  'ORDER ITEMS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: darkText,
                  ),
                ),

                const SizedBox(height: 12),

                ...cartItems.map(
                  (item) => Card(
                    color: Colors.white,
                    child: ListTile(
                      title: Text(
                        item.product.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('Quantity: ${item.quantity}'),
                      trailing: Text(
                        '₹${(item.product.price * item.quantity).toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: mocha,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'PRICE DETAILS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: darkText,
                  ),
                ),

                const SizedBox(height: 12),

                _checkoutRow('Subtotal', '₹${subtotal.toStringAsFixed(0)}'),

                if (widget.discount > 0)
                  _checkoutRow(
                    'Discount',
                    '-₹${widget.discount.toStringAsFixed(0)}',
                  ),

                const Divider(height: 25),

                _checkoutRow(
                  'Total Amount',
                  '₹${total.toStringAsFixed(0)}',
                  isTotal: true,
                ),

                const SizedBox(height: 25),

                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (savedAddresses.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please add a delivery address first.',
                            ),
                          ),
                        );
                        return;
                      }

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PaymentScreen(
                            address: savedAddresses[selectedAddress],
                            discount: widget.discount,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: mocha,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'CONTINUE TO PAYMENT',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

Widget _checkoutRow(String title, String value, {bool isTotal = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: darkText,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal ? 17 : 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: mocha,
            fontWeight: FontWeight.bold,
            fontSize: isTotal ? 18 : 14,
          ),
        ),
      ],
    ),
  );
}
// PART 16 - PAYMENT SCREEN

class PaymentScreen extends StatefulWidget {
  final DeliveryAddress address;
  final double discount;

  const PaymentScreen({super.key, required this.address, this.discount = 0});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String selectedPayment = 'Cash on Delivery';
  bool isPlacingOrder = false;

  double get subtotal {
    return cartItems.fold(
      0,
      (total, item) => total + item.product.price * item.quantity,
    );
  }

  double get deliveryCharge {
    return subtotal >= 1999 ? 0 : 99;
  }

  double get total {
    return subtotal + deliveryCharge - widget.discount;
  }

  void placeOrder() {
    if (!mounted) {
      return;
    }
    if (cartItems.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Your cart is empty')));
      return;
    }
    if (selectedPayment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a payment method.')),
      );
      return;
    }
    if (selectedPayment == 'UPI' || selectedPayment == 'Card Payment') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$selectedPayment demo payment successful!'),
          backgroundColor: Colors.green,
        ),
      );
    }
    if (isPlacingOrder) {
      return;
    }

    setState(() {
      isPlacingOrder = true;
    });

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => OrderConfirmationScreen(
          address: widget.address,
          paymentMethod: selectedPayment,
          orderTotal: total,
        ),
      ),
    );
  }

  Widget paymentOption(String title, String subtitle, IconData icon) {
    return Card(
      color: Colors.white,
      child: RadioListTile<String>(
        value: title,
        groupValue: selectedPayment,
        activeColor: mocha,
        onChanged: isPlacingOrder
            ? null
            : (value) {
                setState(() {
                  selectedPayment = value!;
                });
              },
        secondary: Icon(icon, color: mocha, size: 28),
        title: Text(
          title,
          style: const TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'Payment',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'SELECT PAYMENT METHOD',
            style: TextStyle(
              color: darkText,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          paymentOption(
            'Cash on Delivery',
            'Pay when your order arrives',
            Icons.local_shipping_outlined,
          ),

          paymentOption(
            'UPI',
            'Demo UPI payment selection',
            Icons.account_balance,
          ),

          paymentOption(
            'Card Payment',
            'Demo debit / credit card selection',
            Icons.credit_card,
          ),

          const SizedBox(height: 25),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ORDER SUMMARY',
                  style: TextStyle(
                    color: darkText,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 15),

                _checkoutRow('Subtotal', '₹${subtotal.toStringAsFixed(0)}'),

                if (widget.discount > 0)
                  _checkoutRow(
                    'Discount',
                    '-₹${widget.discount.toStringAsFixed(0)}',
                  ),
                const Divider(height: 25),

                _checkoutRow(
                  'Total Amount',
                  '₹${total.toStringAsFixed(0)}',
                  isTotal: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E6D8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: isPlacingOrder
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    'PLACE ORDER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
          ),

          const SizedBox(height: 22),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: isPlacingOrder ? null : placeOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: mocha,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'PLACE ORDER',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
// PART 17 - ORDER CONFIRMATION SCREEN

class OrderConfirmationScreen extends StatefulWidget {
  final DeliveryAddress address;
  final String paymentMethod;
  final double orderTotal;

  const OrderConfirmationScreen({
    super.key,
    required this.address,
    required this.paymentMethod,
    required this.orderTotal,
  });

  @override
  State<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen> {
  late final String orderId;

  @override
  void initState() {
    super.initState();

    orderId = 'ASO${DateTime.now().microsecondsSinceEpoch}';

    orderHistory.add(
      OrderRecord(
        orderId: orderId,
        total: widget.orderTotal,
        paymentMethod: widget.paymentMethod,
        date: DateTime.now(),
        status: 'Confirmed',
        address: widget.address,
      ),
    );

    _saveOrderAndClearCart();
  }

  Future<void> _saveOrderAndClearCart() async {
    await saveOrderHistory();

    cartItems.clear();

    await saveCartAndWishlist();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Order Confirmation',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 25),

            Container(
              height: 95,
              width: 95,
              decoration: const BoxDecoration(
                color: Color(0xFFE4F2E5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 65,
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'Thank You!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: mocha,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Your order has been placed successfully.',
              textAlign: TextAlign.center,
              style: TextStyle(color: darkText, fontSize: 15),
            ),

            const SizedBox(height: 28),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ORDER DETAILS',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: darkText,
                      fontSize: 16,
                    ),
                  ),

                  const Divider(height: 25),

                  _orderInfoRow('Order ID', orderId),

                  _orderInfoRow('Payment Method', widget.paymentMethod),

                  _orderInfoRow(
                    'Total Amount',
                    '₹${widget.orderTotal.toStringAsFixed(0)}',
                  ),

                  _orderInfoRow('Order Status', 'Confirmed'),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DELIVERY ADDRESS',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: darkText,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    widget.address.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: mocha,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    '${widget.address.house}, '
                    '${widget.address.street}, '
                    '${widget.address.city}, '
                    '${widget.address.state} - '
                    '${widget.address.pinCode}',
                    style: const TextStyle(color: darkText),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'Phone: ${widget.address.phone}',
                    style: const TextStyle(color: darkText),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const HomeScreen()),
                    (route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: mocha,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'CONTINUE SHOPPING',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _orderInfoRow(String title, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(title, style: const TextStyle(color: darkText)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(color: mocha, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}
// PART 18 - ORDER HISTORY SCREEN

class OrderRecord {
  final String orderId;
  final double total;
  final String paymentMethod;
  final DateTime date;
  String status;
  final DeliveryAddress address;

  OrderRecord({
    required this.orderId,
    required this.total,
    required this.paymentMethod,
    required this.date,
    required this.status,
    required this.address,
  });
  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'total': total,
      'paymentMethod': paymentMethod,
      'date': date.toIso8601String(),
      'status': status,
      'address': address.toJson(),
    };
  }

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    return OrderRecord(
      orderId: json['orderId'],
      total: (json['total'] as num).toDouble(),
      paymentMethod: json['paymentMethod'],
      date: DateTime.parse(json['date']),
      status: json['status'],
      address: DeliveryAddress.fromJson(
        Map<String, dynamic>.from(json['address']),
      ),
    );
  }
}

List<OrderRecord> orderHistory = [];

Future<void> saveOrderHistory() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    final orderData = orderHistory.map((order) => order.toJson()).toList();

    await prefs.setString('orderHistory', jsonEncode(orderData));
  } catch (e) {
    debugPrint('Order history saving failed: $e');
  }
}

Future<void> loadOrderHistory() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString('orderHistory');

    if (savedData != null) {
      final List<dynamic> orderData = jsonDecode(savedData);

      orderHistory = orderData.map((item) {
        return OrderRecord.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    }
  } catch (e) {
    orderHistory = [];
    debugPrint('Order history loading failed: $e');
  }
}

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'My Orders',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: orderHistory.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 75,
                    color: lightBrown,
                  ),
                  SizedBox(height: 15),
                  Text(
                    'No Orders Yet',
                    style: TextStyle(
                      color: darkText,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Your orders will appear here.',
                    style: TextStyle(color: mocha),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orderHistory.length,
              itemBuilder: (context, index) {
                final order = orderHistory[orderHistory.length - 1 - index];

                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'ORDER DETAILS',
                              style: TextStyle(
                                color: mocha,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Icon(
                              Icons.shopping_bag_outlined,
                              color: mocha,
                            ),
                          ],
                        ),

                        const Divider(height: 22),

                        _historyRow('Order ID', order.orderId),

                        _historyRow(
                          'Date',
                          '${order.date.day}/${order.date.month}/${order.date.year}',
                        ),

                        _historyRow(
                          'Amount',
                          '₹${order.total.toStringAsFixed(0)}',
                        ),

                        _historyRow('Payment', order.paymentMethod),

                        _historyRow('Status', order.status),

                        const Divider(height: 22),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: order.status == 'Cancelled'
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            OrderTrackingScreen(order: order),
                                      ),
                                    );
                                  },
                            icon: const Icon(Icons.local_shipping_outlined),
                            label: const Text('Track Order'),
                            style: TextButton.styleFrom(foregroundColor: mocha),
                          ),
                        ),
                        if (order.status == 'Confirmed' ||
                            order.status == 'Processing')
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Cancel Order?'),
                                    content: const Text(
                                      'Are you sure you want to cancel this order?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(dialogContext);
                                        },
                                        child: const Text('No'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          setState(() {
                                            order.status = 'Cancelled';
                                          });

                                          saveOrderHistory();

                                          Navigator.pop(dialogContext);
                                        },
                                        child: const Text(
                                          'Yes, Cancel',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              child: const Text(
                                'Cancel Order',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ),
                        const Text(
                          'Delivery Address',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),

                        const SizedBox(height: 6),
                        if (order.status == 'Delivered' &&
                            DateTime.now().difference(order.date).inDays <= 7)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ReturnExchangeScreen(
                                      orderId: order.orderId,
                                    ),
                                  ),
                                );
                              },
                              child: const Text(
                                'Return / Exchange',
                                style: TextStyle(color: mocha),
                              ),
                            ),
                          ),

                        const SizedBox(height: 10),
                        Text(
                          '${order.address.name}, '
                          '${order.address.house}, '
                          '${order.address.street}, '
                          '${order.address.city}, '
                          '${order.address.state} - '
                          '${order.address.pinCode}',
                          style: const TextStyle(color: mocha, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

Widget _historyRow(String title, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: darkText)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(color: mocha, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}
// PART 19 - ORDER TRACKING SCREEN

class OrderTrackingScreen extends StatelessWidget {
  final OrderRecord order;

  const OrderTrackingScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> steps = [
      {
        'title': 'Confirmed',
        'subtitle': 'Your order has been confirmed.',
        'icon': Icons.check_circle_outline,
      },
      {
        'title': 'Processing',
        'subtitle': 'Your order is being processed.',
        'icon': Icons.inventory_2_outlined,
      },
      {
        'title': 'Packed',
        'subtitle': 'Your order has been packed.',
        'icon': Icons.inventory_outlined,
      },
      {
        'title': 'Shipped',
        'subtitle': 'Your order is on its way.',
        'icon': Icons.local_shipping_outlined,
      },
      {
        'title': 'Out for Delivery',
        'subtitle': 'Your order is out for delivery.',
        'icon': Icons.delivery_dining,
      },
      {
        'title': 'Delivered',
        'subtitle': 'Your order has been delivered.',
        'icon': Icons.home_outlined,
      },
    ];
    final int statusIndex = steps.indexWhere(
      (step) => step['title'] == order.status,
    );

    final int currentStatusIndex = statusIndex < 0 ? 0 : statusIndex;
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(title: const Text('Track Order')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ORDER TRACKING',
            style: TextStyle(
              color: mocha,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Order ID: ${order.orderId}',
            style: const TextStyle(color: darkText),
          ),

          const SizedBox(height: 8),

          Text(
            'Total: ₹${order.total.toStringAsFixed(0)}',
            style: const TextStyle(color: mocha, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 25),

          if (order.status == 'Cancelled')
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.cancel, color: Colors.red),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This order has been cancelled.',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (order.status != 'Cancelled') ...[
            const Text(
              'Delivery Progress',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),

            const SizedBox(height: 20),

            ...List.generate(steps.length, (index) {
              final bool completed = index <= currentStatusIndex;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Icon(
                        steps[index]['icon'] as IconData,
                        color: completed ? mocha : lightBrown,
                        size: 28,
                      ),
                      if (index != steps.length - 1)
                        Container(width: 2, height: 48, color: lightBrown),
                    ],
                  ),

                  const SizedBox(width: 15),

                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[index]['title'] as String,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: completed ? mocha : darkText,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            steps[index]['subtitle'] as String,
                            style: const TextStyle(color: mocha, fontSize: 12),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],

          const SizedBox(height: 15),

          const Text(
            'Delivery Address',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
              color: darkText,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '${order.address.name}, '
            '${order.address.house}, '
            '${order.address.street}, '
            '${order.address.city}, '
            '${order.address.state} - '
            '${order.address.pinCode}',
            style: const TextStyle(color: mocha),
          ),
        ],
      ),
    );
  }
}
// PART 20 - PROFILE SCREEN

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String customerName = 'ASORA Customer';
  String customerEmail = 'customer@example.com';
  String customerPhone = '';

  void editProfile() {
    final nameController = TextEditingController(text: customerName);
    final emailController = TextEditingController(text: customerEmail);
    final phoneController = TextEditingController(text: customerPhone);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email Address'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty ||
                  !nameController.text.contains('@') &&
                      emailController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter your details.')),
                );
                return;
              }

              setState(() {
                customerName = nameController.text.trim();
                customerEmail = emailController.text.trim();
                customerPhone = phoneController.text.trim();
              });

              Navigator.pop(dialogContext);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget profileOption(IconData icon, String title, VoidCallback onTap) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: mocha),
        title: Text(
          title,
          style: const TextStyle(color: darkText, fontWeight: FontWeight.w500),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: mocha),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(color: mocha, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 15),

          const Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: lightBrown,
              child: Icon(Icons.person, size: 55, color: Colors.white),
            ),
          ),

          const SizedBox(height: 15),

          Center(
            child: Text(
              customerName,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
          ),

          const SizedBox(height: 5),

          Center(
            child: Text(customerEmail, style: const TextStyle(color: mocha)),
          ),

          const SizedBox(height: 5),

          if (customerPhone.isNotEmpty)
            Center(
              child: Text(customerPhone, style: const TextStyle(color: mocha)),
            ),

          const SizedBox(height: 20),

          profileOption(Icons.edit_outlined, 'Edit Profile', editProfile),

          profileOption(Icons.shopping_bag_outlined, 'My Orders', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
            );
          }),

          profileOption(Icons.favorite_border, 'My Wishlist', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WishlistScreen()),
            );
          }),

          profileOption(Icons.location_on_outlined, 'My Addresses', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddressScreen()),
            );
          }),

          profileOption(Icons.support_agent, 'Help & Support', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
            );
          }),

          profileOption(Icons.settings_outlined, 'Settings', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
          }),

          const SizedBox(height: 15),

          profileOption(Icons.logout, 'Logout', () {
            showDialog(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Logout'),
                content: const Text('Are you sure you want to logout?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(dialogContext);

                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('isLoggedIn', false);

                      if (!context.mounted) return;

                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    child: const Text('Logout'),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
// PART 21 - HELP & SUPPORT SCREEN

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  Widget faqItem(String question, String answer) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        iconColor: mocha,
        collapsedIconColor: mocha,
        title: Text(
          question,
          style: const TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: Text(
              answer,
              style: const TextStyle(color: mocha, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Icon(Icons.support_agent, size: 75, color: mocha),

          const SizedBox(height: 12),

          const Center(
            child: Text(
              'How can we help you?',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Frequently Asked Questions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: mocha,
            ),
          ),

          const SizedBox(height: 12),

          faqItem(
            'How can I track my order?',
            'Open My Orders from your profile and select your order to view its tracking information.',
          ),

          faqItem(
            'How can I cancel an order?',
            'Contact customer support for assistance with cancellation.',
          ),

          faqItem(
            'What payment methods are available?',
            'ASORA demo supports Cash on Delivery, UPI and Card payment selection.',
          ),

          faqItem(
            'How can I return a product?',
            'Visit the Return & Exchange section to view the return process.',
          ),

          faqItem(
            'How can I change my delivery address?',
            'Open My Addresses from your profile to manage saved addresses.',
          ),

          const SizedBox(height: 20),

          const Text(
            'Contact Support',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: mocha,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            color: Colors.white,
            child: const ListTile(
              leading: Icon(Icons.email_outlined, color: mocha),
              title: Text('Email Support'),
              subtitle: Text('support@asora.example'),
            ),
          ),

          Card(
            color: Colors.white,
            child: const ListTile(
              leading: Icon(Icons.access_time, color: mocha),
              title: Text('Support Hours'),
              subtitle: Text('Monday - Saturday, 10 AM - 6 PM'),
            ),
          ),
        ],
      ),
    );
  }
}

// PART 22 - RETURN & EXCHANGE SCREEN

class ReturnExchangeRecord {
  final String orderId;
  final String requestType;
  final String reason;
  final DateTime date;
  final String status;

  ReturnExchangeRecord({
    required this.orderId,
    required this.requestType,
    required this.reason,
    required this.date,
    required this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'requestType': requestType,
      'reason': reason,
      'date': date.toIso8601String(),
      'status': status,
    };
  }

  factory ReturnExchangeRecord.fromJson(Map<String, dynamic> json) {
    return ReturnExchangeRecord(
      orderId: json['orderId'],
      requestType: json['requestType'],
      reason: json['reason'],
      date: DateTime.parse(json['date']),
      status: json['status'],
    );
  }
}

List<ReturnExchangeRecord> returnExchangeRequests = [];

Future<void> saveReturnExchangeRequests() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    final data = returnExchangeRequests
        .map((request) => request.toJson())
        .toList();

    await prefs.setString('returnExchangeRequests', jsonEncode(data));
  } catch (e) {
    debugPrint('Return/exchange saving failed: $e');
  }
}

Future<void> loadReturnExchangeRequests() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString('returnExchangeRequests');

    if (savedData != null) {
      final List<dynamic> data = jsonDecode(savedData);

      returnExchangeRequests = data.map((item) {
        return ReturnExchangeRecord.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    }
  } catch (e) {
    returnExchangeRequests = [];
    debugPrint('Return/exchange loading failed: $e');
  }
}

class ReturnExchangeScreen extends StatefulWidget {
  final String orderId;

  const ReturnExchangeScreen({super.key, required this.orderId});
  @override
  State<ReturnExchangeScreen> createState() => _ReturnExchangeScreenState();
}

class _ReturnExchangeScreenState extends State<ReturnExchangeScreen> {
  String requestType = 'Return';
  String selectedReason = 'Wrong product received';
  String requestStatus = '';
  String get orderId => widget.orderId;

  final List<String> reasons = [
    'Wrong product received',
    'Damaged product',
    'Size issue',
    'Quality issue',
    'Product not as described',
    'Other reason',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(title: const Text('Return & Exchange')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.assignment_return_outlined, size: 65, color: mocha),

          const SizedBox(height: 15),

          const Text(
            'Return or Exchange Request',

            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),

          const SizedBox(height: 25),
          const SizedBox(height: 12),

          Text(
            'Order ID: $orderId',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: mocha,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const Text(
            'Request Type',
            style: TextStyle(fontWeight: FontWeight.bold, color: darkText),
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            value: requestType,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            items: ['Return', 'Exchange'].map((type) {
              return DropdownMenuItem(value: type, child: Text(type));
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  requestType = value;
                });
              }
            },
          ),

          const SizedBox(height: 22),

          const Text(
            'Reason',
            style: TextStyle(fontWeight: FontWeight.bold, color: darkText),
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            value: selectedReason,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            items: reasons.map((reason) {
              return DropdownMenuItem(value: reason, child: Text(reason));
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  selectedReason = value;
                });
              }
            },
          ),

          const SizedBox(height: 25),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: mocha,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(15),
              ),
              onPressed: () async {
                final orderIndex = orderHistory.indexWhere(
                  (order) => order.orderId == orderId,
                );

                if (orderIndex == -1 ||
                    orderHistory[orderIndex].status != 'Delivered' ||
                    DateTime.now().difference(orderHistory[orderIndex].date) >
                        const Duration(days: 7)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Return period of 7 days has expired.'),
                    ),
                  );
                  return;
                }

                if (selectedReason.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please select a reason')),
                  );
                  return;
                }
                final existingRequest = returnExchangeRequests.any(
                  (request) => request.orderId == orderId,
                );

                if (existingRequest) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'A return/exchange request already exists for this order.',
                      ),
                    ),
                  );
                  return;
                }

                setState(() {
                  requestStatus =
                      '$requestType request submitted successfully!';

                  returnExchangeRequests.add(
                    ReturnExchangeRecord(
                      orderId: orderId,
                      requestType: requestType,
                      reason: selectedReason,
                      date: DateTime.now(),
                      status: 'Submitted',
                    ),
                  );
                });

                await saveReturnExchangeRequests();

                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(requestStatus)));
              },
              child: const Text('Submit Request'),
            ),
          ),

          if (requestStatus.isNotEmpty) ...[
            const SizedBox(height: 20),

            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: const Text('Request Status'),
                subtitle: Text(requestStatus),
              ),
            ),
          ],
          if (returnExchangeRequests.isNotEmpty) ...[
            const SizedBox(height: 25),

            const Text(
              'Previous Requests',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),

            const SizedBox(height: 10),

            ...returnExchangeRequests
                .where((request) => request.orderId == orderId)
                .map(
                  (request) => Card(
                    color: Colors.white,
                    child: ListTile(
                      title: Text(request.requestType),
                      subtitle: Text(
                        'Reason: ${request.reason}\n'
                        'Status: ${request.status}',
                      ),
                      leading: const Icon(
                        Icons.assignment_return,
                        color: mocha,
                      ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
// PART 23 - SETTINGS SCREEN

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notificationsEnabled = true;
  bool darkModeEnabled = false;

  void showInformation(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Preferences',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: mocha,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            color: Colors.white,
            child: SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined, color: mocha),
              title: const Text('Notifications'),
              subtitle: const Text('Manage app notifications'),
              value: notificationsEnabled,
              onChanged: (value) {
                setState(() {
                  notificationsEnabled = value;
                });
              },
            ),
          ),

          Card(
            color: Colors.white,
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined, color: mocha),
              title: const Text('Dark Mode'),
              subtitle: const Text('Dark appearance preference'),
              value: darkModeEnabled,
              onChanged: (value) {
                setState(() {
                  darkModeEnabled = value;
                });
              },
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: mocha,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: mocha),
              title: const Text('Privacy Policy'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                showInformation(
                  'Privacy Policy',
                  'ASORA demo app. Personal information and account data are not connected to a real server.',
                );
              },
            ),
          ),

          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(Icons.description_outlined, color: mocha),
              title: const Text('Terms & Conditions'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                showInformation(
                  'Terms & Conditions',
                  'ASORA is a fashion shopping application demo created for learning and project demonstration.',
                );
              },
            ),
          ),

          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(Icons.info_outline, color: mocha),
              title: const Text('About ASORA'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                showInformation(
                  'About ASORA',
                  'ASORA is a fashion shopping application for clothing, footwear, accessories, jewellery and beauty products.',
                );
              },
            ),
          ),

          const SizedBox(height: 25),

          const Center(
            child: Text(
              'ASORA',
              style: TextStyle(
                color: mocha,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
              ),
            ),
          ),

          const SizedBox(height: 5),

          const Center(
            child: Text('App Version 1.0.0', style: TextStyle(color: darkText)),
          ),
        ],
      ),
    );
  }
}
// ==========================================
// PART 24 - ONBOARDING SCREEN
// ==========================================

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int currentPage = 0;

  final List<Map<String, dynamic>> onboardingData = [
    {
      'icon': Icons.checkroom_rounded,
      'title': 'Discover Your Style',
      'description':
          'Explore beautiful fashion collections made to match your style.',
    },
    {
      'icon': Icons.favorite_rounded,
      'title': 'Find Your Favorites',
      'description':
          'Discover clothing, footwear and accessories you will love.',
    },
    {
      'icon': Icons.shopping_bag_rounded,
      'title': 'Shop With Ease',
      'description':
          'Enjoy a simple and smooth shopping experience with ASORA.',
    },
  ];

  void goToHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                  );
                },
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    color: mocha,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: onboardingData.length,
                onPageChanged: (index) {
                  setState(() {
                    currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  final page = onboardingData[index];

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 220,
                          width: 220,
                          decoration: BoxDecoration(
                            color: lightBrown,
                            borderRadius: BorderRadius.circular(40),
                          ),
                          child: Icon(
                            page['icon'] as IconData,
                            size: 100,
                            color: mocha,
                          ),
                        ),
                        const SizedBox(height: 45),
                        Text(
                          page['title'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          page['description'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.6,
                            color: darkText,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                onboardingData.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: currentPage == index ? 25 : 8,
                  decoration: BoxDecoration(
                    color: currentPage == index ? mocha : lightBrown,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    if (currentPage < onboardingData.length - 1) {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    } else {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                      );
                    }
                  },
                  child: Text(
                    currentPage == onboardingData.length - 1
                        ? 'Get Started'
                        : 'Next',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
// ==========================================
// PART 25 - LOGIN SCREEN
// ==========================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter email and password')),
      );
      return;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(emailController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);

    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Demo login successful!')));

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 25),

              const Center(
                child: Text(
                  'ASORA',
                  style: TextStyle(
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    color: mocha,
                  ),
                ),
              ),

              const SizedBox(height: 35),

              const Text(
                'Welcome Back!',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Login to continue your shopping journey.',
                style: TextStyle(fontSize: 15, color: darkText),
              ),

              const SizedBox(height: 35),

              const Text(
                'Email Address',
                style: TextStyle(fontWeight: FontWeight.w600, color: darkText),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Enter your email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Password',
                style: TextStyle(fontWeight: FontWeight.w600, color: darkText),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: InputDecoration(
                  hintText: 'Enter your password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscurePassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ForgotPasswordScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(color: mocha),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: login,
                  child: const Text(
                    'Login',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegistrationScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    "Don't have an account? Register",
                    style: TextStyle(color: mocha),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// ==========================================
// PART 26 - REGISTRATION SCREEN
// ==========================================

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void register() {
    if (nameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty ||
        confirmPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all the fields')),
      );
      return;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(emailController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address')),
      );
      return;
    }

    if (passwordController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters')),
      );
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Registration successful!')));

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 15),

              const Center(
                child: Text(
                  'ASORA',
                  style: TextStyle(
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    color: mocha,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'Create Account',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Join ASORA and discover your style.',
                style: TextStyle(fontSize: 15, color: darkText),
              ),

              const SizedBox(height: 30),

              const Text(
                'Full Name',
                style: TextStyle(fontWeight: FontWeight.w600, color: darkText),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Enter your full name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Email Address',
                style: TextStyle(fontWeight: FontWeight.w600, color: darkText),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Enter your email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Password',
                style: TextStyle(fontWeight: FontWeight.w600, color: darkText),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: InputDecoration(
                  hintText: 'Create password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscurePassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Confirm Password',
                style: TextStyle(fontWeight: FontWeight.w600, color: darkText),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: confirmPasswordController,
                obscureText: obscureConfirmPassword,
                decoration: InputDecoration(
                  hintText: 'Confirm your password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscureConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        obscureConfirmPassword = !obscureConfirmPassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: register,
                  child: const Text(
                    'Create Account',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Already have an account? Login',
                    style: TextStyle(color: mocha),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// ==========================================
// PART 27 - FORGOT PASSWORD SCREEN
// ==========================================

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController emailController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  void resetPassword() {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email address')),
      );
      return;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password reset feature is currently in demo mode.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: vanilla,
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 35),

              const Center(
                child: Text(
                  'ASORA',
                  style: TextStyle(
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    color: mocha,
                  ),
                ),
              ),

              const SizedBox(height: 55),

              const Center(
                child: Icon(Icons.lock_reset, size: 75, color: mocha),
              ),

              const SizedBox(height: 30),

              const Center(
                child: Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Enter your registered email address. '
                'We will help you reset your password.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: darkText),
              ),

              const SizedBox(height: 35),

              const Text(
                'Email Address',
                style: TextStyle(fontWeight: FontWeight.w600, color: darkText),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Enter your registered email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: resetPassword,
                  child: const Text(
                    'Reset Password',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Back to Login',
                    style: TextStyle(color: mocha),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
