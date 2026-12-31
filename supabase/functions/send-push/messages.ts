// What a push says and where tapping it goes, in the reader's language. The wording matches the app's in-app
// notifications (app/lib/l10n), so the lock screen and the bell say the same thing.

/** One row from public.claim_pushes. */
export type QueuedPush = {
  kind: string;
  actor_id: string | null;
  subject_id: string | null;
  conversation_id: string | null;
  message_kind: string | null;
  preview: string | null;
  actor_name: string | null;
  group_title: string | null;
  language: "en" | "hi";
  tokens: string[];
};

export type PushContent = {
  title: string;
  body: string;
  /** The app screen to open, as a path in the app's router. */
  route: string;
  /** Pushes with the same tag replace each other on the phone: one line per chat, like WhatsApp. */
  tag: string;
};

type Catalog = {
  someone: string;
  newMessage: string;
  photo: string;
  voice: string;
  general: string;
  kinds: Record<string, (name: string) => string>;
};

const catalogs: Record<"en" | "hi", Catalog> = {
  en: {
    someone: "Someone",
    newMessage: "New message",
    photo: "Photo",
    voice: "Voice message",
    general: "You have a new update",
    kinds: {
      post_liked: (name) => `${name} liked your post`,
      post_commented: (name) => `${name} commented on your post`,
      comment_replied: (name) => `${name} replied to your comment`,
      comment_liked: (name) => `${name} liked your comment`,
      connection_requested: (name) => `${name} wants to connect with you`,
      connection_accepted: (name) => `${name} accepted your request`,
      new_follower: (name) => `${name} started following you`,
      follow_requested: (name) => `${name} wants to follow you`,
      follow_accepted: (name) => `${name} accepted your follow request`,
      team_invite: (name) => `${name} wants to add you to their team`,
      team_joined: (name) => `${name} joined your team`,
      group_invite: (name) => `${name} invited you to a group. Tap to join`,
      contact_request: (name) => `${name} from a company sent you an offer. Tap to see it`,
      content_removed: () => "We removed something you shared because it broke the ProCap rules",
      moderation_warning: () =>
        "Warning: something you shared broke the ProCap rules. Three warnings close your account",
      verification_approved: () => "You are RERA verified. Your tick now shows everywhere",
      verification_rejected: () => "Your RERA check was not approved. Tap to see why and send again",
      business_approved: () => "Your company is verified. Open the company dashboard to start",
      business_rejected: () => "Your business details were not approved. Tap to see why",
      company_invite: (name) => `${name} invited you to work with their company. Tap to see it`,
      course_approved: () => "Your course was approved. It is now live in Explore",
      course_rejected: () => "Your course was not approved. Tap to see why",
    },
  },
  hi: {
    someone: "किसी ने",
    newMessage: "नया मैसेज",
    photo: "फ़ोटो",
    voice: "आवाज़ वाला मैसेज",
    general: "आपके लिए कुछ नया है",
    kinds: {
      post_liked: (name) => `${name} ने आपकी पोस्ट लाइक की`,
      post_commented: (name) => `${name} ने आपकी पोस्ट पर कमेंट किया`,
      comment_replied: (name) => `${name} ने आपके कमेंट का जवाब दिया`,
      comment_liked: (name) => `${name} ने आपका कमेंट लाइक किया`,
      connection_requested: (name) => `${name} आपसे जुड़ना चाहते हैं`,
      connection_accepted: (name) => `${name} ने आपकी रिक्वेस्ट मंज़ूर की`,
      new_follower: (name) => `${name} ने आपको फ़ॉलो किया`,
      follow_requested: (name) => `${name} आपको फ़ॉलो करना चाहते हैं`,
      follow_accepted: (name) => `${name} ने आपकी फ़ॉलो रिक्वेस्ट मंज़ूर की`,
      team_invite: (name) => `${name} आपको अपनी टीम में जोड़ना चाहते हैं`,
      team_joined: (name) => `${name} आपकी टीम में जुड़े`,
      group_invite: (name) => `${name} ने आपको एक ग्रुप में बुलाया है। जुड़ने के लिए टैप करें`,
      contact_request: (name) => `एक कंपनी से ${name} ने आपको ऑफ़र भेजा है। देखने के लिए टैप करें`,
      content_removed: () => "आपकी शेयर की गई चीज़ ProCap के नियम तोड़ती थी, इसलिए हमने उसे हटा दिया",
      moderation_warning: () =>
        "चेतावनी: आपकी शेयर की गई चीज़ ProCap के नियम तोड़ती है। तीन चेतावनी पर अकाउंट बंद हो जाता है",
      verification_approved: () => "आप RERA वेरिफ़ाइड हैं। अब आपका टिक हर जगह दिखेगा",
      verification_rejected: () => "आपका RERA चेक मंज़ूर नहीं हुआ। वजह देखने और दोबारा भेजने के लिए टैप करें",
      business_approved: () => "आपकी कंपनी वेरिफ़ाइड है। शुरू करने के लिए कंपनी डैशबोर्ड खोलें",
      business_rejected: () => "आपकी बिज़नेस जानकारी मंज़ूर नहीं हुई। वजह देखने के लिए टैप करें",
      company_invite: (name) => `${name} ने आपको अपनी कंपनी के साथ काम करने का न्योता दिया। देखने के लिए टैप करें`,
      course_approved: () => "आपका कोर्स मंज़ूर हो गया। अब यह Explore में दिख रहा है",
      course_rejected: () => "आपका कोर्स मंज़ूर नहीं हुआ। वजह देखने के लिए टैप करें",
    },
  },
};

/** The same screens the app's notification list opens (app/lib/features/notifications/app_notification.dart). */
function notificationRoute(push: QueuedPush): string {
  switch (push.kind) {
    case "post_liked":
    case "post_commented":
    case "comment_replied":
    case "comment_liked":
      return push.subject_id ? `/home/posts/${push.subject_id}/comments` : "/home/notifications";
    case "connection_requested":
      return "/profile/network";
    case "connection_accepted":
    case "new_follower":
    case "follow_accepted":
    case "team_joined":
      return push.actor_id ? `/home/people/${push.actor_id}` : "/home/notifications";
    case "follow_requested":
      return "/home/notifications/follow-requests";
    case "team_invite":
      return "/profile?tab=team";
    case "group_invite":
      return "/chats/group-invites";
    case "verification_rejected":
      return "/profile/verify";
    case "business_approved":
    case "business_rejected":
      return "/profile/business";
    case "contact_request":
      return "/chats/company-requests";
    case "company_invite":
      return push.subject_id ? `/home/companies/${push.subject_id}` : "/home/notifications";
    case "course_approved":
    case "course_rejected":
      return "/profile/courses";
    default:
      return "/home/notifications";
  }
}

function messageText(push: QueuedPush, words: Catalog): string {
  if (push.message_kind === "photo") return words.photo;
  if (push.message_kind === "voice") return words.voice;
  return push.preview ?? words.newMessage;
}

export function pushContent(push: QueuedPush): PushContent {
  const words = catalogs[push.language] ?? catalogs.en;
  const name = push.actor_name ?? words.someone;
  if (push.kind === "chat_message" && push.conversation_id) {
    const text = messageText(push, words);
    const route = `/chats/${push.conversation_id}`;
    const tag = `chat-${push.conversation_id}`;
    // A group shows its name on top and who wrote each line, like WhatsApp.
    if (push.group_title) return { title: push.group_title, body: `${name}: ${text}`, route, tag };
    return { title: name, body: text, route, tag };
  }
  const body = words.kinds[push.kind]?.(name) ?? words.general;
  return { title: "ProCap", body, route: notificationRoute(push), tag: `${push.kind}-${push.subject_id ?? push.actor_id}` };
}
