/*
 * Link-time fills for Mesa NVK on original Switch newlib/libnx.
 * Official devkitA64 does not ship Vulkan; this port links a static NVK ICD.
 */
#include <errno.h>
#include <malloc.h>
#include <pthread.h>
#include <pwd.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>
#include <dirent.h>
#include <stdio.h>

#include <switch.h>

#ifndef MAP_FAILED
#define MAP_FAILED ((void*)-1)
#endif

#define NVK_WEAK __attribute__((weak))

NVK_WEAK ssize_t getrandom(void* buf, size_t buflen, unsigned int flags)
{
	(void)flags;
	randomGet(buf, buflen);
	return (ssize_t)buflen;
}

NVK_WEAK int posix_memalign(void** memptr, size_t alignment, size_t size)
{
	if (alignment < sizeof(void*) || (alignment & (alignment - 1)) != 0)
		return EINVAL;
	void* p = memalign(alignment, size);
	if (!p)
		return ENOMEM;
	*memptr = p;
	return 0;
}

NVK_WEAK uid_t getuid(void) { return 0; }
NVK_WEAK uid_t geteuid(void) { return 0; }
NVK_WEAK gid_t getgid(void) { return 0; }
NVK_WEAK gid_t getegid(void) { return 0; }

static long get_available_processor_count(void)
{
	u64 core_mask = 0;
	if (R_FAILED(svcGetInfo(&core_mask, InfoType_CoreMask, CUR_PROCESS_HANDLE, 0)) || core_mask == 0)
		return 3;
	return (long)__builtin_popcountll(core_mask);
}

NVK_WEAK long sysconf(int name)
{
	switch (name)
	{
#ifdef _SC_PAGESIZE
	case _SC_PAGESIZE: return 4096;
#elif defined(_SC_PAGE_SIZE)
	case _SC_PAGE_SIZE: return 4096;
#endif
#ifdef _SC_PHYS_PAGES
	case _SC_PHYS_PAGES: return (3ll * 1024 * 1024 * 1024) / 4096;
#endif
#ifdef _SC_NPROCESSORS_CONF
	case _SC_NPROCESSORS_CONF: return get_available_processor_count();
#endif
#ifdef _SC_NPROCESSORS_ONLN
	case _SC_NPROCESSORS_ONLN: return get_available_processor_count();
#endif
	default:
		(void)name;
		return -1;
	}
}

NVK_WEAK int pthread_sigmask(int how, const sigset_t* set, sigset_t* oldset)
{
	(void)how;
	(void)set;
	if (oldset)
		memset(oldset, 0, sizeof(*oldset));
	return 0;
}

NVK_WEAK int pthread_setname_np(pthread_t thread, const char* name)
{
	(void)thread;
	(void)name;
	return 0;
}

NVK_WEAK int pthread_getattr_np(pthread_t thread, pthread_attr_t* attr)
{
	(void)thread;
	if (!attr)
		return EINVAL;
	return pthread_attr_init(attr);
}

NVK_WEAK int flock(int fd, int operation)
{
	(void)fd;
	(void)operation;
	return 0;
}

NVK_WEAK int dirfd(DIR* dirp)
{
	(void)dirp;
	errno = ENOTSUP;
	return -1;
}

NVK_WEAK int fstatat(int fd, const char* path, struct stat* buf, int flag)
{
	(void)fd;
	(void)path;
	(void)buf;
	(void)flag;
	errno = ENOTSUP;
	return -1;
}

NVK_WEAK int getpwuid_r(uid_t uid, struct passwd* pwd, char* buf, size_t buflen, struct passwd** result)
{
	(void)uid;
	(void)pwd;
	(void)buf;
	(void)buflen;
	if (result)
		*result = NULL;
	return ENOTSUP;
}

NVK_WEAK void* mmap(void* addr, size_t length, int prot, int flags, int fd, off_t offset)
{
	(void)addr;
	(void)length;
	(void)prot;
	(void)flags;
	(void)fd;
	(void)offset;
	errno = ENOTSUP;
	return MAP_FAILED;
}

NVK_WEAK void* mmap64(void* addr, size_t length, int prot, int flags, int fd, off_t offset)
{
	return mmap(addr, length, prot, flags, fd, offset);
}

NVK_WEAK int munmap(void* addr, size_t length)
{
	(void)addr;
	(void)length;
	errno = ENOTSUP;
	return -1;
}

NVK_WEAK int mprotect(void* addr, size_t len, int prot)
{
	(void)addr;
	(void)len;
	(void)prot;
	errno = ENOTSUP;
	return -1;
}

NVK_WEAK int clock_nanosleep(clockid_t clock_id, int flags, const struct timespec* request, struct timespec* remain)
{
	(void)clock_id;
	(void)flags;
	if (!request)
		return EINVAL;
	if (remain)
	{
		remain->tv_sec = 0;
		remain->tv_nsec = 0;
	}
	return nanosleep(request, remain);
}

NVK_WEAK int pipe2(int pipefd[2], int flags)
{
	(void)pipefd;
	(void)flags;
	errno = ENOTSUP;
	return -1;
}

NVK_WEAK int sched_getaffinity(pid_t pid, size_t cpusetsize, void* mask)
{
	(void)pid;
	(void)cpusetsize;
	(void)mask;
	errno = ENOTSUP;
	return -1;
}

NVK_WEAK void* dlopen(const char* filename, int flags)
{
	(void)filename;
	(void)flags;
	return NULL;
}

NVK_WEAK void* dlsym(void* handle, const char* symbol)
{
	(void)handle;
	(void)symbol;
	return NULL;
}

NVK_WEAK int dlclose(void* handle)
{
	(void)handle;
	return 0;
}

NVK_WEAK char* dlerror(void)
{
	return "dlopen is not available on Switch";
}

NVK_WEAK int accept4(int sockfd, void* addr, unsigned int* addrlen, int flags)
{
	(void)sockfd;
	(void)addr;
	(void)addrlen;
	(void)flags;
	errno = ENOTSUP;
	return -1;
}

NVK_WEAK int gettid(void)
{
	return 1;
}
