import type { Metadata } from "next";
import { BoomerangGame } from "./BoomerangGame";

export const metadata: Metadata = {
  description: "拖住、瞄準、放手。去程回程都算分，接住再丟。",
};

export default function Home() {
  return <BoomerangGame />;
}
