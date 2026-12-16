################################################################################
#
# tensorflow-lite
#
################################################################################

TENSORFLOW_LITE_CUSTOM_VERSION = 2.22.0
TENSORFLOW_LITE_CUSTOM_SITE =  $(call github,tensorflow,tensorflow,v$(TENSORFLOW_LITE_CUSTOM_VERSION))
TENSORFLOW_LITE_CUSTOM_INSTALL_STAGING = YES
TENSORFLOW_LITE_CUSTOM_LICENSE = Apache-2.0
TENSORFLOW_LITE_CUSTOM_LICENSE_FILES = LICENSE
TENSORFLOW_LITE_CUSTOM_SUBDIR = tensorflow/lite
TENSORFLOW_LITE_CUSTOM_SUPPORTS_IN_SOURCE_BUILD = NO
TENSORFLOW_LITE_CUSTOM_DEPENDENCIES += \
	host-pkgconf \
	host-flatbuffers \
	cpuinfo \
	eigen \
	farmhash \
	fft2d \
	flatbuffers \
	gemmlowp \
	libabseil-cpp \
	neon-2-sse

# Build Abseil as C++17 so absl::optional/string_view/... are the std types
LIBABSEIL_CPP_CONF_OPTS += -DCMAKE_CXX_STANDARD=17

TENSORFLOW_LITE_CUSTOM_CONF_OPTS = \
	-Dabsl_DIR=$(STAGING_DIR)/usr/lib/cmake/absl \
	-DBUILD_SHARED_LIBS=ON \
	-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) -I$(STAGING_DIR)/usr/include/gemmlowp" \
	-DCMAKE_FIND_PACKAGE_PREFER_CONFIG=ON \
	-DCMAKE_POSITION_INDEPENDENT_CODE=ON \
	-DEigen3_DIR=$(STAGING_DIR)/usr/share/eigen3/cmake \
	-DFETCHCONTENT_FULLY_DISCONNECTED=ON \
	-DFETCHCONTENT_QUIET=OFF \
	-DFFT2D_SOURCE_DIR=$(STAGING_DIR)/usr/include/fft2d \
	-DFlatBuffers_DIR=$(STAGING_DIR)/usr/lib/cmake/flatbuffers \
	-DNEON_2_SSE_DIR=$(STAGING_DIR)/usr/lib/cmake/NEON_2_SSE \
	-DSYSTEM_FARMHASH=ON \
	-DTFLITE_ENABLE_EXTERNAL_DELEGATE=ON \
	-DTFLITE_ENABLE_GPU=OFF \
	-DTFLITE_ENABLE_INSTALL=ON \
	-DTFLITE_ENABLE_MMAP=ON \
	-DTFLITE_ENABLE_NNAPI=OFF \
	-DTFLITE_HOST_TOOLS_DIR=$(HOST_DIR)/bin

TENSORFLOW_LITE_CUSTOM_CONF_OPTS += -DTENSORFLOW_SOURCE_DIR=$(@D)

define TENSORFLOW_LITE_CUSTOM_FIX_ABSL_MUTEXLOCK
	grep -rlE 'absl::(Reader|Writer)?MutexLock' $(@D)/tensorflow/lite \
	| xargs -r $(SED) 's/absl::\(Reader\|Writer\)\{0,1\}MutexLock \([A-Za-z_][A-Za-z0-9_]*\)(\([A-Za-z_][A-Za-z0-9_.>-]*\))/absl::\1MutexLock \2(\&\3)/g'
endef
TENSORFLOW_LITE_CUSTOM_POST_PATCH_HOOKS += TENSORFLOW_LITE_CUSTOM_FIX_ABSL_MUTEXLOCK

define TENSORFLOW_LITE_CUSTOM_FIX_ABSL_MUTEXLOCK
	grep -rlE 'absl::(Reader|Writer)?MutexLock' $(@D)/tensorflow/lite \
	| xargs -r $(SED) 's/absl::\(Reader\|Writer\)\{0,1\}MutexLock \([A-Za-z_][A-Za-z0-9_]*\)(\([A-Za-z_][A-Za-z0-9_.>-]*\))/absl::\1MutexLock \2(\&\3)/g'
	$(SED) 's/std::nullopt/absl::nullopt/g' $(@D)/tensorflow/lite/core/tools/verifier.cc
endef

define TENSORFLOW_LITE_CUSTOM_FFT2D_FIX
	mkdir -p $(@D)/tensorflow/lite/buildroot-build/fft2d
	touch $(@D)/tensorflow/lite/buildroot-build/fft2d/readme2d.txt
endef
TENSORFLOW_LITE_CUSTOM_PRE_CONFIGURE_HOOKS += TENSORFLOW_LITE_CUSTOM_FFT2D_FIX

#TENSORFLOW_LITE_CUSTOM_ML_DTYPES_COMMIT = 7d76ca1ec833487f61a019188b43376d7eae8c33
TENSORFLOW_LITE_CUSTOM_ML_DTYPES_COMMIT = 00d98cd92ade342fef589c0470379abb27baebe9
TENSORFLOW_LITE_CUSTOM_EXTRA_DOWNLOADS = \
	https://github.com/jax-ml/ml_dtypes/archive/$(TENSORFLOW_LITE_CUSTOM_ML_DTYPES_COMMIT).tar.gz
define TENSORFLOW_LITE_CUSTOM_ML_DTYPES_FIX
	mkdir -p $(@D)/tensorflow/lite/buildroot-build/ml_dtypes
	tar -xf $(TENSORFLOW_LITE_CUSTOM_DL_DIR)/$(TENSORFLOW_LITE_CUSTOM_ML_DTYPES_COMMIT).tar.gz \
		--strip-components=1 \
		-C $(@D)/tensorflow/lite/buildroot-build/ml_dtypes
endef
TENSORFLOW_LITE_CUSTOM_PRE_CONFIGURE_HOOKS += TENSORFLOW_LITE_CUSTOM_ML_DTYPES_FIX

define TENSORFLOW_LITE_CUSTOM_DISABLE_PROTO_SUBDIRS
	$(SED) '/add_subdirectory(.*\(profiling\/proto\|tools\/benchmark\|examples\/label_image\|core\/example\)/ s/^/#/' \
		$(@D)/tensorflow/lite/CMakeLists.txt
endef
TENSORFLOW_LITE_CUSTOM_PRE_CONFIGURE_HOOKS += TENSORFLOW_LITE_CUSTOM_DISABLE_PROTO_SUBDIRS

ifeq ($(BR2_PACKAGE_RUY),y)
TENSORFLOW_LITE_CUSTOM_DEPENDENCIES += ruy
TENSORFLOW_LITE_CUSTOM_CONF_OPTS += -DTFLITE_ENABLE_RUY=ON
else
TENSORFLOW_LITE_CUSTOM_CONF_OPTS += -DTFLITE_ENABLE_RUY=OFF
endif

ifeq ($(BR2_PACKAGE_XNNPACK),y)
TENSORFLOW_LITE_CUSTOM_DEPENDENCIES += xnnpack
TENSORFLOW_LITE_CUSTOM_CONF_OPTS += -DTFLITE_ENABLE_XNNPACK=ON -Dxnnpack_POPULATED=ON
else
TENSORFLOW_LITE_CUSTOM_CONF_OPTS += -DTFLITE_ENABLE_XNNPACK=OFF
endif

$(eval $(cmake-package))
