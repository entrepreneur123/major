# Jigsaw Joy release shrinking rules.
#
# Nothing in this app is reached by reflection or from JavaScript by name:
#  - no addJavascriptInterface (the JS bridge is androidx.webkit's WebMessageListener, a plain
#    Kotlin lambda; androidx.webkit ships its own consumer rules for its boundary interfaces),
#  - MainActivity / FileProvider are kept by the AAPT-generated manifest rules,
#  - org.json is part of the platform.
# So no -keep rules are needed. Keep line numbers for readable crash stack traces (the mapping
# file is in app/build/outputs/mapping/release/ and should be uploaded to Play Console).
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
