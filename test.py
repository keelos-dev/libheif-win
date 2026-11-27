"""Loads the built heif.dll and decodes libheif's own example picture with it."""
import ctypes
import os
import sys

here = os.path.dirname(os.path.abspath(__file__))
d = ctypes.CDLL(os.path.join(here, 'work', 'out', 'heif.dll'))


class Err(ctypes.Structure):
    _fields_ = [('code', ctypes.c_int), ('subcode', ctypes.c_int), ('message', ctypes.c_char_p)]


d.heif_get_version.restype = ctypes.c_char_p
d.heif_context_alloc.restype = ctypes.c_void_p
for name in ('heif_context_read_from_memory_without_copy', 'heif_context_get_primary_image_handle', 'heif_decode_image'):
    getattr(d, name).restype = Err
d.heif_image_get_plane_readonly.restype = ctypes.POINTER(ctypes.c_ubyte)
print('libheif', d.heif_get_version().decode(), 'HEVC decoder:', d.heif_have_decoder_for_format(1))
data = open(os.path.join(here, 'work', 'libheif', 'examples', 'example.heic'), 'rb').read()
ctx = ctypes.c_void_p(d.heif_context_alloc())
handle, image, stride = ctypes.c_void_p(), ctypes.c_void_p(), ctypes.c_int()
for err in (d.heif_context_read_from_memory_without_copy(ctx, data, ctypes.c_size_t(len(data)), None),
            d.heif_context_get_primary_image_handle(ctx, ctypes.byref(handle)),
            d.heif_decode_image(handle, ctypes.byref(image), 1, 11, None)):     # RGB, interleaved RGBA
    if err.code:
        sys.exit('failed: %s' % err.message.decode())
size = (d.heif_image_get_width(image, 10), d.heif_image_get_height(image, 10))
pixels = d.heif_image_get_plane_readonly(image, 10, ctypes.byref(stride))
print('example.heic', size, 'stride', stride.value, 'first pixel', bytes(pixels[0:4]).hex())
if size != (1280, 854) or stride.value < 1280 * 4:
    sys.exit('not the picture that was expected')
