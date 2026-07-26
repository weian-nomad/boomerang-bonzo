import type { Metadata } from "next";
import { BoomerangGameV2 } from "./BoomerangGameV2";

export const metadata: Metadata = {
  description:
    "五關單機荒野巡迴。拖曳丟鏢，去程誘騙、回程解題，進度只存在這台裝置。",
};

export default function Home() {
  return <BoomerangGameV2 />;
}
