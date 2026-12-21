// Il2Cpp.mm — حلّ il2cpp API في وقت التشغيل (بدون جيلبريك)
#include "Il2Cpp.h"
#include "Mem.h"
#include "Offsets.h"
#include <dlfcn.h>
#include <string.h>
#include <stdlib.h>

namespace IL2 {

// ---- أنواع الدوال ----
typedef void *(*f_domain_get)(void);
typedef size_t (*f_domain_get_assemblies)(void *, void **);
typedef void *(*f_assembly_get_image)(void *);
typedef const char *(*f_image_get_name)(void *);
typedef void *(*f_class_from_name)(void *, const char *, const char *);
typedef void *(*f_class_get_method_from_name)(void *, const char *, int);
typedef void *(*f_class_get_field_from_name)(void *, const char *);
typedef size_t (*f_field_get_offset)(void *);
typedef void *(*f_class_get_fields)(void *, void **);
typedef const char *(*f_field_get_name)(void *);
typedef void *(*f_object_new)(void *);
typedef void *(*f_class_from_object)(void *);
typedef void *(*f_object_unbox)(void *);
typedef void (*f_field_static_get_value)(void *, void *);
typedef void (*f_field_static_set_value)(void *, void *);
typedef void *(*f_method_get_pointer)(void *);
typedef void *(*f_gc_walk)(void *); // غير مستخدم افتراضياً

static f_domain_get p_domain_get = nullptr;
static f_domain_get_assemblies p_domain_get_assemblies = nullptr;
static f_assembly_get_image p_assembly_get_image = nullptr;
static f_image_get_name p_image_get_name = nullptr;
static f_class_from_name p_class_from_name = nullptr;
static f_class_get_method_from_name p_class_get_method_from_name = nullptr;
static f_class_get_field_from_name p_class_get_field_from_name = nullptr;
static f_field_get_offset p_field_get_offset = nullptr;
static f_class_get_fields p_class_get_fields = nullptr;
static f_field_get_name p_field_get_name = nullptr;
static f_object_new p_object_new = nullptr;
static f_class_from_object p_class_from_object = nullptr;
static f_object_unbox p_object_unbox = nullptr;
static f_field_static_get_value p_field_static_get_value = nullptr;
static f_field_static_set_value p_field_static_set_value = nullptr;
static f_method_get_pointer p_method_get_pointer = nullptr;

static bool bound = false;

static void *sym(const char *n) {
    void *h = dlopen(NULL, RTLD_NOW);
    void *p = h ? dlsym(h, n) : nullptr;
    if (!p) {
        // بعض البنيات تحذف الـ exports → نجرّب libil2cpp
        static void *h2 = nullptr;
        if (!h2) h2 = dlopen("@executable_path/Frameworks/libil2cpp.dylib", RTLD_NOW);
        if (h2) p = dlsym(h2, n);
    }
    return p;
}

// خريطة بديلة: إذا ما كانت الدوال مُصدّرة، نستخدم الإزاحات من Offsets.h
static void *fallback(const char *n) {
    uintptr_t base = appBase();
    for (int i = 0; kIl2CppSymbols[i].name != nullptr; ++i) {
        if (strcmp(kIl2CppSymbols[i].name, n) == 0 && kIl2CppSymbols[i].off) {
            return (void *)(base + kIl2CppSymbols[i].off);
        }
    }
    return nullptr;
}

#define BIND_REQ(var, name)                                      \
    do {                                                         \
        var = (decltype(var))(sym(name) ? sym(name) : fallback(name)); \
        if (!var) return false;                                  \
    } while (0)

#define BIND_OPT(var, name)                                      \
    do {                                                         \
        var = (decltype(var))(sym(name) ? sym(name) : fallback(name)); \
    } while (0)

bool init(void) {
    if (bound) return true;
    BIND_REQ(p_domain_get, "il2cpp_domain_get");
    BIND_REQ(p_domain_get_assemblies, "il2cpp_domain_get_assemblies");
    BIND_REQ(p_assembly_get_image, "il2cpp_assembly_get_image");
    BIND_REQ(p_image_get_name, "il2cpp_image_get_name");
    BIND_REQ(p_class_from_name, "il2cpp_class_from_name");
    BIND_REQ(p_class_get_method_from_name, "il2cpp_class_get_method_from_name");
    BIND_REQ(p_class_get_field_from_name, "il2cpp_class_get_field_from_name");
    BIND_REQ(p_field_get_offset, "il2cpp_field_get_offset");
    BIND_OPT(p_class_get_fields, "il2cpp_class_get_fields");
    BIND_OPT(p_field_get_name, "il2cpp_field_get_name");
    BIND_OPT(p_object_new, "il2cpp_object_new");
    BIND_OPT(p_class_from_object, "il2cpp_object_get_class");
    BIND_OPT(p_object_unbox, "il2cpp_object_unbox");
    BIND_OPT(p_field_static_get_value, "il2cpp_field_static_get_value");
    BIND_OPT(p_field_static_set_value, "il2cpp_field_static_set_value");
    p_method_get_pointer = (f_method_get_pointer)(sym("il2cpp_method_get_pointer")
                                                  ? sym("il2cpp_method_get_pointer")
                                                  : fallback("il2cpp_method_get_pointer"));
    bound = true;
    return true;
}

void *domain(void) { return p_domain_get ? p_domain_get() : nullptr; }

void *assemblyImage(const char *asmName) {
    if (!p_domain_get_assemblies || !p_assembly_get_image) return nullptr;
    size_t n = 0;
    void **asms = (void **)p_domain_get_assemblies(p_domain_get(), &n);
    if (!asms || n == 0) return nullptr;
    void *img = nullptr;
    for (size_t i = 0; i < n; ++i) {
        void *im = p_assembly_get_image(asms[i]);
        const char *nm = (im && p_image_get_name) ? p_image_get_name(im) : nullptr;
        if (nm && strcasecmp(nm, asmName) == 0) { img = im; break; }
    }
    return img;
}

void *klassInImage(void *image, const char *ns, const char *name) {
    if (!image || !p_class_from_name) return nullptr;
    return p_class_from_name(image, ns, name);
}

void *klass(const char *ns, const char *name) {
    void *img = assemblyImage(kAssemblyName);
    if (!img) return nullptr;
    void *k = klassInImage(img, ns, name);
    if (k) return k;
    // بعض المشاريع تحط كل الأسماء في global namespace
    return klassInImage(img, "", name);
}

void *method(void *klass, const char *name, int argc) {
    if (!klass || !p_class_get_method_from_name) return nullptr;
    return p_class_get_method_from_name(klass, name, argc);
}

void *field(void *klass, const char *name) {
    if (!klass || !p_class_get_field_from_name) return nullptr;
    return p_class_get_field_from_name(klass, name);
}

size_t fieldOffset(void *klass, const char *name) {
    void *f = field(klass, name);
    if (f && p_field_get_offset) return p_field_get_offset(f);
    return (size_t)-1;
}

void *staticFieldAddr(void *klass, const char *name) {
    void *f = field(klass, name);
    if (!f) return nullptr;
    if (p_field_static_get_value) {
        void *out = nullptr;
        p_field_static_get_value(f, &out);
        if (out) return out;
    }
    // fallback: klass->static_fields عند 0xB8 ثم الإزاحة
    size_t off = p_field_get_offset ? p_field_get_offset(f) : (size_t)-1;
    if (off == (size_t)-1) return nullptr;
    void *sf = rd<void *>((uintptr_t)klass + 0xB8);
    if (!sf) return nullptr;
    return (void *)((uintptr_t)sf + off);
}

void *objectNew(void *klass) { return (klass && p_object_new) ? p_object_new(klass) : nullptr; }

uintptr_t methodPtr(void *m) {
    if (!m) return 0;
    if (p_method_get_pointer) {
        void *p = p_method_get_pointer(m);
        if (p) return (uintptr_t)p;
    }
    // MethodInfo->methodPointer هو أول حقل في أغلب الإصدارات
    uintptr_t p = rd<uintptr_t>((uintptr_t)m);
    return p;
}

void *klassOf(void *obj) {
    if (!obj || !p_class_from_object) return nullptr;
    return p_class_from_object(obj);
}

bool strToUtf8(void *s, char *out, int maxLen) {
    if (!s || !out || maxLen <= 1) return false;
    int32_t len = rd<int32_t>((uintptr_t)s + 0x10);   // Il2CppString->length
    if (len <= 0 || len > 512) { out[0] = 0; return false; }
    if (len > maxLen - 1) len = maxLen - 1;
    const uint16_t *chars = (const uint16_t *)((uintptr_t)s + 0x14);
    int o = 0;
    for (int i = 0; i < len; ++i) {
        uint16_t c = rd<uint16_t>((uintptr_t)&chars[i]);
        if (c < 0x80) out[o++] = (char)c;
        else if (c < 0x800) { out[o++] = (char)(0xC0 | (c >> 6)); out[o++] = (char)(0x80 | (c & 0x3F)); }
        else { out[o++] = (char)(0xE0 | (c >> 12)); out[o++] = (char)(0x80 | ((c >> 6) & 0x3F)); out[o++] = (char)(0x80 | (c & 0x3F)); }
        if (o >= maxLen - 4) break;
    }
    out[o] = 0;
    return o > 0;
}

void *listItems(void *list, int *outCount) {
    if (!list) return nullptr;
    void *k = klassOf(list);
    size_t offItems = fieldOffset(k, "_items");
    size_t offSize  = fieldOffset(k, "_size");
    if (offItems == (size_t)-1 || offSize == (size_t)-1) return nullptr;
    uintptr_t items = rd<uintptr_t>((uintptr_t)list + offItems);
    int32_t sz = rd<int32_t>((uintptr_t)list + offSize);
    if (outCount) *outCount = sz;
    // مصفوفة il2cpp: أول 4 بايت طول العنصر، ثم العناصر
    return (void *)(items + 0x20);
}

} // namespace IL2
