import { DemoExperience } from "../../components/demo-experience";
import { redirect } from "next/navigation";
export const metadata = { title: "Explore Just1date — Interactive preview" };
export default function Page() {
  if (process.env.NEXT_PUBLIC_ENABLE_DEMO !== "true" && process.env.WORKSTATION_MODE !== "true") {
    redirect("/auth/register");
  }
  return <DemoExperience/>;
}
