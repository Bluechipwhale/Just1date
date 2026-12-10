import { VideoCallScreen } from "../../../components/video-call";
export default async function CallPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ mode?: string }>;
}) {
  const { id } = await params;
  const { mode } = await searchParams;
  return <VideoCallScreen id={id} audioOnly={mode === "audio"} />;
}
