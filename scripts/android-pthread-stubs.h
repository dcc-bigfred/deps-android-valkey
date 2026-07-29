/* Stubs for pthread cancellation APIs missing from Android Bionic.
 * Avoid including pthread.h here: -include runs before other headers. */
#ifndef BIGFRED_ANDROID_PTHREAD_STUBS_H
#define BIGFRED_ANDROID_PTHREAD_STUBS_H

#ifdef __ANDROID__
#ifndef PTHREAD_CANCEL_ENABLE
#define PTHREAD_CANCEL_ENABLE 0
#endif
#ifndef PTHREAD_CANCEL_DISABLE
#define PTHREAD_CANCEL_DISABLE 1
#endif
#ifndef PTHREAD_CANCEL_ASYNCHRONOUS
#define PTHREAD_CANCEL_ASYNCHRONOUS 0
#endif
#ifndef PTHREAD_CANCEL_DEFERRED
#define PTHREAD_CANCEL_DEFERRED 1
#endif

static inline int pthread_setcancelstate(int state, int *oldstate) {
    (void)state;
    (void)oldstate;
    return 0;
}

static inline int pthread_setcanceltype(int type, int *oldtype) {
    (void)type;
    (void)oldtype;
    return 0;
}

/* pthread_t is long on Android Bionic; accept any integer width via macro. */
#define pthread_cancel(thread) ((void)(thread), 0)

#endif /* __ANDROID__ */

#endif /* BIGFRED_ANDROID_PTHREAD_STUBS_H */
