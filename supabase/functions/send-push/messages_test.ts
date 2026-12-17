import { assertEquals } from "jsr:@std/assert@1";
import { pushContent, type QueuedPush } from "./messages.ts";
import { fcmMessage } from "./fcm.ts";

const base: QueuedPush = {
  kind: "post_liked",
  actor_id: "actor-1",
  subject_id: "post-1",
  conversation_id: null,
  message_kind: null,
  preview: null,
  actor_name: "Ravi Sharma",
  group_title: null,
  language: "en",
  tokens: ["token-1"],
};

Deno.test("a like says who liked it and opens the post", () => {
  assertEquals(pushContent(base), {
    title: "ProCap",
    body: "Ravi Sharma liked your post",
    route: "/home/posts/post-1/comments",
    tag: "post_liked-post-1",
  });
});

Deno.test("the text follows the reader's language", () => {
  assertEquals(pushContent({ ...base, language: "hi" }).body, "Ravi Sharma ने आपकी पोस्ट लाइक की");
});

Deno.test("an unknown kind still says something, and opens the notifications", () => {
  const content = pushContent({ ...base, kind: "answer_accepted" });
  assertEquals([content.body, content.route], ["You have a new update", "/home/notifications"]);
});

Deno.test("a deleted actor is someone", () => {
  assertEquals(pushContent({ ...base, kind: "new_follower", actor_name: null }).body, "Someone started following you");
});

Deno.test("a direct message shows the sender and the text, and opens the chat", () => {
  const push = { ...base, kind: "chat_message", conversation_id: "chat-1", message_kind: "text", preview: "Plot visit at 5?" };
  assertEquals(pushContent(push), { title: "Ravi Sharma", body: "Plot visit at 5?", route: "/chats/chat-1", tag: "chat-chat-1" });
});

Deno.test("with previews off a message only says it is new", () => {
  const push = { ...base, kind: "chat_message", conversation_id: "chat-1", message_kind: "text", preview: null, language: "hi" as const };
  assertEquals(pushContent(push).body, "नया मैसेज");
});

Deno.test("a group shows its name and who wrote; photos and voice notes are named", () => {
  const push = { ...base, kind: "chat_message", conversation_id: "chat-2", message_kind: "photo", group_title: "Ajmer Road team" };
  assertEquals([pushContent(push).title, pushContent(push).body], ["Ajmer Road team", "Ravi Sharma: Photo"]);
  assertEquals(pushContent({ ...push, message_kind: "voice", group_title: null }).body, "Voice message");
});

Deno.test("in the browser a tap opens the screen in the web app", () => {
  const message = fcmMessage("token-1", pushContent(base), "https://procap-app.vercel.app").message;
  assertEquals(message.webpush.fcm_options?.link, "https://procap-app.vercel.app/#/home/posts/post-1/comments");
  assertEquals(message.data, { route: "/home/posts/post-1/comments" });
});

Deno.test("a verified company is told so, and opens its business account", () => {
  const content = pushContent({ ...base, kind: "business_approved", actor_id: null, subject_id: "company-1" });
  assertEquals([content.body, content.route], ["Your company is verified. Open the company dashboard to start", "/profile/business"]);
});
