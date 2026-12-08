from pathlib import Path
import json
import argparse
import shutil
import subprocess
import tempfile
parser = argparse.ArgumentParser(description="Build an isolated native Onyx QA app and run UI checks on a simulator.")
parser.add_argument("--device", required=True, help="Simulator UDID from xcrun simctl list devices")
args = parser.parse_args()
repo = Path(__file__).resolve().parents[1]
base = Path(tempfile.mkdtemp(prefix="onyx-native-qa-"))
(base/'NativeQA.swift').write_text('''import SwiftUI
@main
struct NativeQA: App {
    init() {
        if ProcessInfo.processInfo.arguments.contains("--qa-reset") {
            UserDefaults.standard.removePersistentDomain(forName: Bundle.main.bundleIdentifier!)
        }
    }
    var body: some Scene { WindowGroup { RootGateView() } }
}
''')
shutil.copyfile(repo/'Tests/NativeUITests.swift', base/'QAUITests.swift')
# A separate QA app compiles the actual native sources without the production server router or SDKs.
project=base/'NativeQA.xcodeproj';project.mkdir(exist_ok=True)
objects={};counter=0

def obj(kind, **fields):
 global counter
 counter+=1;k=f'{counter:024X}';objects[k]={'isa':kind,**fields};return k

def ref(path,kind='sourcecode.swift'):
 return obj('PBXFileReference',lastKnownFileType=kind,path=str(path),sourceTree='<absolute>')
files=[p for p in (repo/'Onyx Finance').glob('*.swift') if p.name not in ['WebFlowRootView.swift','AppDelegate.swift','Onyx_FinanceApp.swift']]+[base/'NativeQA.swift']
apprefs=[ref(p) for p in files];testref=ref(base/'QAUITests.swift')
appProduct=obj('PBXFileReference',explicitFileType='wrapper.application',path='NativeQA.app',sourceTree='BUILT_PRODUCTS_DIR')
testProduct=obj('PBXFileReference',explicitFileType='wrapper.cfbundle',path='QAUITests.xctest',sourceTree='BUILT_PRODUCTS_DIR')
group=obj('PBXGroup',children=apprefs+[testref,appProduct,testProduct],sourceTree='<group>')

def configs(settings):
 ids=[obj('XCBuildConfiguration',buildSettings=settings,name=name) for name in ['Debug','Release']]
 return obj('XCConfigurationList',buildConfigurations=ids,defaultConfigurationIsVisible=0,defaultConfigurationName='Debug')
common={'SDKROOT':'iphoneos','IPHONEOS_DEPLOYMENT_TARGET':'16.0','SWIFT_VERSION':'5.0','CODE_SIGNING_ALLOWED':'NO','GENERATE_INFOPLIST_FILE':'YES','SUPPORTED_PLATFORMS':'iphoneos iphonesimulator','TARGETED_DEVICE_FAMILY':'1,2'}
projconfig=configs(common)
appconfig=configs({**common,'PRODUCT_BUNDLE_IDENTIFIER':'com.onyx.nativeqa','PRODUCT_NAME':'NativeQA','INFOPLIST_KEY_UILaunchScreen_Generation':'YES','MARKETING_VERSION':'1.3','CURRENT_PROJECT_VERSION':'2'})
testconfig=configs({**common,'PRODUCT_BUNDLE_IDENTIFIER':'com.onyx.nativeqa.tests','PRODUCT_NAME':'QAUITests','TEST_TARGET_NAME':'NativeQA'})
appPhase=obj('PBXSourcesBuildPhase',buildActionMask=2147483647,files=[obj('PBXBuildFile',fileRef=x) for x in apprefs],runOnlyForDeploymentPostprocessing=0)
testPhase=obj('PBXSourcesBuildPhase',buildActionMask=2147483647,files=[obj('PBXBuildFile',fileRef=testref)],runOnlyForDeploymentPostprocessing=0)
app=obj('PBXNativeTarget',buildConfigurationList=appconfig,buildPhases=[appPhase],buildRules=[],dependencies=[],name='NativeQA',productName='NativeQA',productReference=appProduct,productType='com.apple.product-type.application')
projectID=obj('PBXProject',attributes={'LastUpgradeCheck':'1600'},buildConfigurationList=projconfig,compatibilityVersion='Xcode 14.0',developmentRegion='en',hasScannedForEncodings=0,knownRegions=['en','Base'],mainGroup=group,projectDirPath='',projectRoot='',targets=[])
proxy=obj('PBXContainerItemProxy',containerPortal=projectID,proxyType=1,remoteGlobalIDString=app,remoteInfo='NativeQA')
dep=obj('PBXTargetDependency',target=app,targetProxy=proxy)
test=obj('PBXNativeTarget',buildConfigurationList=testconfig,buildPhases=[testPhase],buildRules=[],dependencies=[dep],name='QAUITests',productName='QAUITests',productReference=testProduct,productType='com.apple.product-type.bundle.ui-testing')
objects[projectID]['targets']=[app,test]
(project/'project.pbxproj').write_text(json.dumps({'archiveVersion':'1','classes':{},'objectVersion':'56','objects':objects,'rootObject':projectID}))
schemes=project/'xcshareddata/xcschemes';schemes.mkdir(parents=True,exist_ok=True)
(schemes/'NativeQA.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3"><BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="NO" buildForArchiving="NO" buildForAnalyzing="YES"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app}" BuildableName="NativeQA.app" BlueprintName="NativeQA" ReferencedContainer="container:NativeQA.xcodeproj"/></BuildActionEntry></BuildActionEntries></BuildAction><TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables><TestableReference skipped="NO"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{test}" BuildableName="QAUITests.xctest" BlueprintName="QAUITests" ReferencedContainer="container:NativeQA.xcodeproj"/></TestableReference></Testables></TestAction></Scheme>''')
print("QA results:", base, flush=True)
subprocess.run([
    "xcodebuild", "-project", str(project), "-scheme", "NativeQA",
    "-destination", "platform=iOS Simulator,id=" + args.device,
    "-derivedDataPath", str(base / "Build"),
    "-resultBundlePath", str(base / "Results.xcresult"),
    "ONLY_ACTIVE_ARCH=YES", "test"
], check=True)
