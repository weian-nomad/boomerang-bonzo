import type { Metadata, Viewport } from "next";
import { headers } from "next/headers";
import "./globals.css";

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  maximumScale: 1,
  userScalable: false,
  viewportFit: "cover",
  themeColor: "#191b2c",
};

export async function generateMetadata(): Promise<Metadata> {
  const requestHeaders = await headers();
  const host =
    requestHeaders.get("x-forwarded-host") ??
    requestHeaders.get("host") ??
    "localhost:3000";
  const protocol =
    requestHeaders.get("x-forwarded-proto") ??
    (host.startsWith("localhost") ? "http" : "https");
  const base = new URL(`${protocol}://${host}`);
  const socialImage = new URL("/og.png", base).toString();

  return {
    metadataBase: base,
    title: {
      default: "鏢袋啦！五關荒野巡迴",
      template: "%s｜鏢袋啦！",
    },
    description:
      "五關單機荒野巡迴。拖曳丟鏢，去程誘騙、回程解題，進度只存在這台裝置。",
    applicationName: "鏢袋啦！",
    icons: {
      icon: "/favicon.svg",
      shortcut: "/favicon.svg",
    },
    openGraph: {
      type: "website",
      locale: "zh_TW",
      title: "鏢袋啦！五關荒野巡迴",
      description: "五關、五種囂張動物。一支鏢去回都算。",
      images: [
        {
          url: socialImage,
          width: 1200,
          height: 630,
          alt: "鏢袋啦！五關單機荒野巡迴遊戲封面",
        },
      ],
    },
    twitter: {
      card: "summary_large_image",
      title: "鏢袋啦！五關荒野巡迴",
      description: "五關、五種囂張動物。一支鏢去回都算。",
      images: [socialImage],
    },
  };
}

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="zh-Hant-TW">
      <body>{children}</body>
    </html>
  );
}
