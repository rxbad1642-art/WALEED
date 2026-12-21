// Game.mm — ربط الهاك بلعبة Unity (IL2CPP)
// ---------------------------------------------------------------------------
//  ★ المكان الوحيد اللي تعدّله عادة ★
//  غيّر أسماء الكلاسات/الحقول تحت حسب لعبتك (تلقاها في dump.cs من Il2CppDumper).
//  ترتيب المحاولات: الكود يجرّب كل اسم في القائمة لحد ما يلقى واحد موجود.
// ---------------------------------------------------------------------------
#include "Game.h"
#include "Il2Cpp.h"
#include "Offsets.h"
#include "Config.h"
#import <UIKit/UIKit.h>
#import <math.h>

#ifdef __cplusplus
extern "C" {
#endif
int DobbyHook(void *address, void *replace_func, void **origin_func);
#ifdef __cplusplus
}
#endif

// ============ ① أسماء الكلاسات في لعبتك ============
static const char *kMgrClasses[]   = { "PlayerManager", "EntityManager", "PlayersManager",
                                       "GameManager", "Players", nullptr };
static const char *kPlayerClasses[]= { "Player", "PlayerController", "EntityPlayer",
                                       "Character", "Actor", "PhotonPlayer", nullptr };
static const char *kListFields[]   = { "allPlayers", "playerList", "players", "list",
                                       "_players", "_list", "m_Players", nullptr };
static const char *kLocalFields[]  = { "localPlayer", "myPlayer", "_localPlayer",
                                       "mainPlayer", "LocalPlayer", nullptr };
static const char *kNameFields[]   = { "playerName", "nickName", "name", "Name", "userName", nullptr };
static const char *kHPFields[]     = { "health", "hp", "currentHealth", "Health", "HP", nullptr };
static const char *kTeamFields[]   = { "team", "teamId", "side", "Team", "teamID", nullptr };
static const char *kFrameMethods[] = { "Update", "LateUpdate", "FixedUpdate", "OnUpdate", nullptr };
static const char *kSingleton[]    = { "Instance", "instance", "_instance", "I", "Singleton", nullptr };

// ============ ② إعدادات ABI / السلوك ============
// لو صار كراش لحظة قراءة المواقع، بدّل هذي إلى 1 (بعض البنيات ترجّع Vec3 بالـ sret)
#define VEC3_SRET 0
// ارتفاع الرأس فوق القدمين (بالمتر) — عدّله حسب اللعبة
#define HEAD_HEIGHT 1.62f
// إذا اللعبة تخزّن الدم 0..1 بدل 0..100
#define HP_IS_FRACTION 0

// ============ حالة داخلية ============
static void *kMgr = nullptr, *kPlayer = nullptr, *kTransform = nullptr, *kCamera = nullptr;
static void *mGetPos = nullptr, *mGetRot = nullptr, *mGetTransform = nullptr;
static void *mSetRot = nullptr, *mGetFov = nullptr, *mGetMainCam = nullptr;
static size_t offName = (size_t)-1, offHP = (size_t)-1, offTeam = (size_t)-1;
static size_t offMgrList = (size_t)-1, offMgrLocal = (size_t)-1;
static char listFieldUsed[64] = {0}, localFieldUsed[64] = {0};
static float sW = 0, sH = 0;

// ---------- أدوات نداء il2cpp ----------
typedef void *MI;

static Vec3 getVec3(uintptr_t fn, void *self, void *mi) {
#if VEC3_SRET
    Vec3 v{0, 0, 0};
    if (fn) ((void (*)(Vec3 *, void *, void *))fn)(&v, self, mi);
    return v;
#else
    if (!fn) return Vec3{0, 0, 0};
    return ((Vec3 (*)(void *, void *))fn)(self, mi);
#endif
}
static float getF(uintptr_t fn, void *self, void *mi) {
    return fn ? ((float (*)(void *, void *))fn)(self, mi) : 0.f;
}
static int getI(uintptr_t fn, void *self, void *mi) {
    return fn ? ((int (*)(void *, void *))fn)(self, mi) : 0;
}

static void *getTransform(void *comp) {
    if (!comp || !mGetTransform) return nullptr;
    return ((void *(*)(void *, void *))IL2::methodPtr(mGetTransform))(comp, mGetTransform);
}

static float normHP(float v) {
#if HP_IS_FRACTION
    if (v > 0.f && v <= 1.0001f) return v * 100.f;
#endif
    return v;
}

void Game_getScreenSize(float *w, float *h) {
    if (sW <= 0) {
        CGSize s = [UIScreen mainScreen].bounds.size;
        sW = (float)MAX(s.width, s.height);   // اللعبة غالباً landscape
        sH = (float)MIN(s.width, s.height);
    }
    if (w) *w = sW;
    if (h) *h = sH;
}

void Game_init(void) {
    kTransform = IL2::klass("UnityEngine", "Transform");
    kCamera    = IL2::klass("UnityEngine", "Camera");
    if (kTransform) {
        mGetPos       = IL2::method(kTransform, "get_position", 0);
        mGetRot       = IL2::method(kTransform, "get_rotation", 0);
        mSetRot       = IL2::method(kTransform, "set_rotation", 1);
    }
    if (kCamera) {
        mGetFov       = IL2::method(kCamera, "get_fieldOfView", 0);
        mGetMainCam   = IL2::method(kCamera, "get_main", 0);
    }
    void *kComp = IL2::klass("UnityEngine", "Component");
    if (kComp) mGetTransform = IL2::method(kComp, "get_transform", 0);

    for (int i = 0; kMgrClasses[i] && !kMgr; ++i) kMgr = IL2::klass(kGameNamespace, kMgrClasses[i]);
    for (int i = 0; kPlayerClasses[i] && !kPlayer; ++i) kPlayer = IL2::klass(kGameNamespace, kPlayerClasses[i]);
    if (!kPlayer) { // جرّب بدون namespace
        for (int i = 0; kPlayerClasses[i] && !kPlayer; ++i) kPlayer = IL2::klass("", kPlayerClasses[i]);
    }

    if (kPlayer) {
        offName = IL2::fieldOffset(kPlayer, kNameFields[0]);
        for (int i = 0; kNameFields[i] && offName == (size_t)-1; ++i)
            offName = IL2::fieldOffset(kPlayer, kNameFields[i]);
        for (int i = 0; kHPFields[i] && offHP == (size_t)-1; ++i)
            offHP = IL2::fieldOffset(kPlayer, kHPFields[i]);
        for (int i = 0; kTeamFields[i] && offTeam == (size_t)-1; ++i)
            offTeam = IL2::fieldOffset(kPlayer, kTeamFields[i]);
    }
    if (kMgr) {
        for (int i = 0; kListFields[i] && offMgrList == (size_t)-1; ++i) {
            offMgrList = IL2::fieldOffset(kMgr, kListFields[i]);
            if (offMgrList != (size_t)-1) snprintf(listFieldUsed, sizeof listFieldUsed, "%s", kListFields[i]);
        }
        for (int i = 0; kLocalFields[i] && offMgrLocal == (size_t)-1; ++i) {
            offMgrLocal = IL2::fieldOffset(kMgr, kLocalFields[i]);
            if (offMgrLocal != (size_t)-1) snprintf(localFieldUsed, sizeof localFieldUsed, "%s", kLocalFields[i]);
        }
    }
    NSLog(@"[OXH] init mgr=%p player=%p list=%s local=%s offName=%zd offHP=%zd offTeam=%zd",
          kMgr, kPlayer, listFieldUsed[0] ? listFieldUsed : "-", localFieldUsed[0] ? localFieldUsed : "-",
          offName, offHP, offTeam);
}

// مدير اللعبة: من حقل ثابت (singleton) أو من static property
static void *mgrInstance(void) {
    if (!kMgr) return nullptr;
    for (int i = 0; kSingleton[i]; ++i) {
        void *v = IL2::staticFieldAddr(kMgr, kSingleton[i]);
        if (v) return v;
    }
    return nullptr;
}

uintptr_t Game_camera(void) {
    if (!kCamera || !mGetMainCam) return 0;
    return (uintptr_t)((void *(*)(void *))IL2::methodPtr(mGetMainCam))(mGetMainCam);
}

uintptr_t Game_localPlayer(void) {
    void *m = mgrInstance();
    if (!m || offMgrLocal == (size_t)-1) return 0;
    return rd<uintptr_t>((uintptr_t)m + offMgrLocal);
}

bool Game_w2s(Vec3 world, Vec2 *out) {
    if (!out) return false;
    uintptr_t cam = Game_camera();
    if (!cam) return false;
    void *camTf = getTransform((void *)cam);
    if (!camTf) return false;
    Vec3 cp = getVec3(IL2::methodPtr(mGetPos), camTf, mGetPos);
    // الدوران: Quaternion (4 floats) عبر get_rotation — نفس ABI
    struct Quat { float x, y, z, w; } r{0, 0, 0, 1};
#if VEC3_SRET
    ((void (*)(void *, void *, void *))IL2::methodPtr(mGetRot))(&r, camTf, mGetRot);
#else
    if (mGetRot) r = ((struct Quat (*)(void *, void *))IL2::methodPtr(mGetRot))(camTf, mGetRot);
#endif
    float fov = mGetFov ? getF(IL2::methodPtr(mGetFov), (void *)cam, mGetFov) : 60.f;
    if (fov < 5.f || fov > 140.f) fov = 60.f;

    float dx = world.x - cp.x, dy = world.y - cp.y, dz = world.z - cp.z;
    // تدوير عكسي بالكواتيرنيون المرافق
    float ix = -r.x, iy = -r.y, iz = -r.z, iw = r.w;
    float tx = iw * dx + iy * dz - iz * dy;
    float ty = iw * dy + iz * dx - ix * dz;
    float tz = iw * dz + ix * dy - iy * dx;
    float tw = -ix * dx - iy * dy - iz * dz;
    float lx = tx * iw + tw * -ix + ty * -iz - tz * -iy;
    float ly = ty * iw + tw * -iy + tz * -ix - tx * -iz;
    float lz = tz * iw + tw * -iz + tx * -iy - ty * -ix;
    if (lz < 0.15f) return false;   // خلف الكاميرا

    Game_getScreenSize(&sW, &sH);
    float aspect = sW / sH;
    float tanHalf = tanf(fov * 0.5f * (float)M_PI / 180.f);
    float ndcX = (lx / lz) / (tanHalf * aspect);
    float ndcY = (ly / lz) / tanHalf;
    if (ndcX < -4.f || ndcX > 4.f || ndcY < -4.f || ndcY > 4.f) return false;

    out->x = (ndcX * 0.5f + 0.5f) * sW;              // Unity: y من تحت
    out->y = (ndcY * 0.5f + 0.5f) * sH;
    return true;
}

void Game_getCameraRotation(float *yaw, float *pitch) {
    uintptr_t cam = Game_camera();
    if (!cam) return;
    void *tf = getTransform((void *)cam);
    if (!tf || !mGetRot) return;
    struct Q { float x, y, z, w; } q{0, 0, 0, 1};
#if VEC3_SRET
    ((void (*)(void *, void *, void *))IL2::methodPtr(mGetRot))(&q, tf, mGetRot);
#else
    q = ((struct Q (*)(void *, void *))IL2::methodPtr(mGetRot))(tf, mGetRot);
#endif
    // تحويل كواتيرنيون → زوايا أويلر (Y = yaw، X = pitch)
    float sinp = 2.f * (q.w * q.x - q.y * q.z);
    if (sinp > 0.9999f) sinp = 0.9999f;
    if (sinp < -0.9999f) sinp = -0.9999f;
    if (pitch) *pitch = asinf(sinp) * 180.f / (float)M_PI;
    if (yaw) *yaw = atan2f(2.f * (q.w * q.y + q.x * q.z),
                           1.f - 2.f * (q.x * q.x + q.y * q.y)) * 180.f / (float)M_PI;
}

void Game_setCameraRotation(float yawDeg, float pitchDeg) {
    uintptr_t cam = Game_camera();
    if (!cam || !mSetRot) return;
    void *tf = getTransform((void *)cam);
    if (!tf) return;
    float cy = cosf(yawDeg * 0.5f * (float)M_PI / 180.f), sy = sinf(yawDeg * 0.5f * (float)M_PI / 180.f);
    float cp = cosf(pitchDeg * 0.5f * (float)M_PI / 180.f), sp = sinf(pitchDeg * 0.5f * (float)M_PI / 180.f);
    struct Q { float x, y, z, w; } q;
    q.x = sp * cy; q.y = sy * cp; q.z = -sp * sy; q.w = cp * cy;
    ((void (*)(void *, struct Q, void *))IL2::methodPtr(mSetRot))(tf, q, mSetRot);
}

int Game_gather(Ent *out, int maxOut) {
    if (!out || maxOut <= 0) return 0;
    void *m = mgrInstance();
    if (!m || offMgrList == (size_t)-1) return 0;
    void *list = (void *)rd<uintptr_t>((uintptr_t)m + offMgrList);
    if (!list) return 0;
    int n = 0;
    void *items = IL2::listItems(list, &n);
    if (!items || n <= 0) return 0;
    if (n > maxOut) n = maxOut;

    uintptr_t local = Game_localPlayer();

    int wrote = 0;
    for (int i = 0; i < n; ++i) {
        uintptr_t p = rd<uintptr_t>((uintptr_t)items + i * 8);
        if (!p || p == 1) continue;
        void *tf = getTransform((void *)p);
        if (!tf) continue;
        Vec3 pos = getVec3(IL2::methodPtr(mGetPos), tf, mGetPos);
        if (pos.x == 0.f && pos.y == 0.f && pos.z == 0.f) continue;

        Ent &e = out[wrote];
        e.self = p;
        e.feet = pos;
        e.head = Vec3{pos.x, pos.y + HEAD_HEIGHT, pos.z};
        e.hp = (offHP != (size_t)-1) ? normHP(rd<float>(p + offHP)) : 100.f;
        e.team = (offTeam != (size_t)-1) ? rd<int>(p + offTeam) : 0;
        e.isLocal = (p == local);
        e.name[0] = 0;
        if (offName != (size_t)-1) {
            uintptr_t s = rd<uintptr_t>(p + offName);
            if (s) IL2::strToUtf8((void *)s, e.name, sizeof e.name);
        }
        if (!e.name[0]) snprintf(e.name, sizeof e.name, "P%d", i);
        // المسافة من اللاعب المحلي
        if (local) {
            void *ltf = getTransform((void *)local);
            Vec3 lp = ltf ? getVec3(IL2::methodPtr(mGetPos), ltf, mGetPos) : Vec3{0, 0, 0};
            float dx = pos.x - lp.x, dy = pos.y - lp.y, dz = pos.z - lp.z;
            e.dist = sqrtf(dx * dx + dy * dy + dz * dz);
        } else {
            e.dist = 0.f;
        }
        wrote++;
    }
    return wrote;
}

// ============ الهوكس ============
typedef void (*t_update)(void *self, void *mi);
static t_update o_mgrUpdate = nullptr;
static void *h_mgrUpdate = nullptr;

extern "C" void oxide_onFrame(const Ent *ents, int count, uintptr_t local);

static void hook_mgrUpdate(void *self, void *mi) {
    if (o_mgrUpdate) o_mgrUpdate(self, mi);
    static Ent buf[MAX_ENT];
    int c = Game_gather(buf, MAX_ENT);
    if (c > 0) oxide_onFrame(buf, c, Game_localPlayer());
}

void Game_installHooks(void) {
    if (!kMgr) return;
    for (int i = 0; kFrameMethods[i] && !h_mgrUpdate; ++i) {
        void *m = IL2::method(kMgr, kFrameMethods[i], 0);
        uintptr_t fn = IL2::methodPtr(m);
        if (!fn) continue;
        if (DobbyHook((void *)fn, (void *)hook_mgrUpdate, (void **)&o_mgrUpdate) == 0) {
            h_mgrUpdate = (void *)fn;
            NSLog(@"[OXH] hooked %s @ %p", kFrameMethods[i], (void *)fn);
        }
    }
    if (!h_mgrUpdate) NSLog(@"[OXH] !! ما لقيت دالة فريم — عدّل kFrameMethods/kMgrClasses");
}

// موضع الكاميرا في العالم (يستخدمه الـ aimbot)
bool Game_cameraPos(Vec3 *out) {
    uintptr_t cam = Game_camera();
    if (!cam || !out) return false;
    void *tf = getTransform((void *)cam);
    if (!tf) return false;
    *out = getVec3(IL2::methodPtr(mGetPos), tf, mGetPos);
    return true;
}

// ===== أدوات إضافية للكاميرا الحرة =====
void Game_setCameraPos(Vec3 p) {
    uintptr_t cam = Game_camera();
    if (!cam) return;
    void *tf = getTransform((void *)cam);
    if (!tf) return;
    void *m = IL2::method(kTransform, "set_position", 1);
    if (!m) return;
#if VEC3_SRET
    ((void (*)(void *, Vec3 *, void *))IL2::methodPtr(m))(tf, &p, m);
#else
    ((void (*)(void *, Vec3, void *))IL2::methodPtr(m))(tf, p, m);
#endif
}

void Game_setCameraParent(void *parent) {
    uintptr_t cam = Game_camera();
    if (!cam) return;
    void *tf = getTransform((void *)cam);
    if (!tf) return;
    void *m = IL2::method(kTransform, "SetParent", 1);
    if (!m) m = IL2::method(kTransform, "set_parent", 1);
    if (!m) return;
    ((void (*)(void *, void *, void *))IL2::methodPtr(m))(tf, parent, m);
}
