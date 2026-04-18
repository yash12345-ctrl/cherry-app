-- ==============================================
-- SUPABASE POSTGRESQL SCHEMA DESIGN
-- ==============================================

-- 1. Custom Types (Enums)
CREATE TYPE user_role AS ENUM ('shop_owner', 'shopper');
CREATE TYPE order_status AS ENUM ('PENDING', 'CONFIRMED', 'SHIPPED', 'DELIVERED', 'CANCELLED');

-- 2. Profiles (Extended from auth.users)
-- Supabase handles auth.users, we use this to store extra user metadata natively
CREATE TABLE public.profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  role user_role DEFAULT 'shopper'::user_role NOT NULL,
  name TEXT,
  fcm_token TEXT,
  preferences JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Shops
CREATE TABLE public.shops (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  owner_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Products
CREATE TABLE public.products (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  shop_id UUID REFERENCES public.shops(id) ON DELETE CASCADE NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
  stock_level INTEGER DEFAULT 0 NOT NULL CHECK (stock_level >= 0),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Orders
CREATE TABLE public.orders (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  shop_id UUID REFERENCES public.shops(id) ON DELETE CASCADE NOT NULL,
  status order_status DEFAULT 'PENDING'::order_status NOT NULL,
  total_price DECIMAL(10, 2) NOT NULL CHECK (total_price >= 0),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. Order Items (Handles many-to-many relationship)
CREATE TABLE public.order_items (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  order_id UUID REFERENCES public.orders(id) ON DELETE CASCADE NOT NULL,
  product_id UUID REFERENCES public.products(id) ON DELETE RESTRICT NOT NULL,
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  price_at_purchase DECIMAL(10, 2) NOT NULL CHECK (price_at_purchase >= 0),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. Receipts
CREATE TABLE public.receipts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  shop_id UUID REFERENCES public.shops(id) ON DELETE CASCADE NOT NULL,
  image_url TEXT,
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ==============================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ==============================================

-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.receipts ENABLE ROW LEVEL SECURITY;

-- Profiles: Users can update their own profile. Anyone can read profiles.
CREATE POLICY "Public profiles are viewable by everyone." ON public.profiles FOR SELECT USING (true);
CREATE POLICY "Users can insert own profile." ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "Users can update own profile." ON public.profiles FOR UPDATE USING (auth.uid() = id);

-- Shops: Viewable by everyone. Managed by owner.
CREATE POLICY "Shops are viewable by everyone." ON public.shops FOR SELECT USING (true);
CREATE POLICY "Shop owners can insert shop." ON public.shops FOR INSERT WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "Shop owners can update own shop." ON public.shops FOR UPDATE USING (auth.uid() = owner_id);

-- Products: Viewable by everyone. Managed by shop owner.
CREATE POLICY "Products are viewable by everyone." ON public.products FOR SELECT USING (true);
CREATE POLICY "Shop owners can manage products." ON public.products FOR ALL USING (
  EXISTS (SELECT 1 FROM public.shops WHERE id = products.shop_id AND owner_id = auth.uid())
);

-- Orders: Viewable by the shopper OR the shop owner. Shoppers create them.
CREATE POLICY "Shoppers can view their own orders." ON public.orders FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Shop owners can view orders to their shops." ON public.orders FOR SELECT USING (
  EXISTS (SELECT 1 FROM public.shops WHERE id = orders.shop_id AND owner_id = auth.uid())
);
CREATE POLICY "Shoppers can insert their own orders." ON public.orders FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Order Items: Viewable if you can view the order.
CREATE POLICY "Users can view items of their orders." ON public.order_items FOR SELECT USING (
  EXISTS (SELECT 1 FROM public.orders WHERE id = order_items.order_id AND user_id = auth.uid())
);
CREATE POLICY "Shop owners can view items of orders to their shops." ON public.order_items FOR SELECT USING (
  EXISTS (
    SELECT 1 FROM public.orders o
    JOIN public.shops s ON o.shop_id = s.id
    WHERE o.id = order_items.order_id AND s.owner_id = auth.uid()
  )
);
CREATE POLICY "Shoppers can insert items for their own orders." ON public.order_items FOR INSERT WITH CHECK (
  EXISTS (SELECT 1 FROM public.orders WHERE id = order_items.order_id AND user_id = auth.uid())
);

-- Receipts: Exclusively managed by shop owner.
CREATE POLICY "Shop owners can manage own receipts." ON public.receipts FOR ALL USING (
  EXISTS (SELECT 1 FROM public.shops WHERE id = receipts.shop_id AND owner_id = auth.uid())
);

-- ==============================================
-- SUPABASE REALTIME CONFIGURATION
-- ==============================================

-- Enable Realtime replication for products table
-- This allows shoppers to subscribe to live stock updates directly from the frontend
ALTER PUBLICATION supabase_realtime ADD TABLE public.products;
