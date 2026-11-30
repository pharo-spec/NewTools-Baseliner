"
I am the superclass of the tests that read baselines: I give them baselines as Tonel text, so that nothing is installed in the image.

`tonelWithMethods:` builds the Tonel file of `BaselineOfProbe` from plain method sources, and `documentWithBaseline:` a document whose `<baseline>` method has the given body inside a `for: #common do:` block. `fixtureTonel` is a richer baseline with a helper method, a dependent project and platform specific blocks.
"
Class {
	#name : 'BslBaselineTestCase',
	#superclass : 'TestCase',
	#category : 'NewTools-Baseliner-Core-Tests',
	#package : 'NewTools-Baseliner-Core-Tests'
}

{ #category : 'testing' }
BslBaselineTestCase class >> isAbstract [

	^ self = BslBaselineTestCase
]

{ #category : 'helpers' }
BslBaselineTestCase >> baseline: aName declaring: aString in: anEnvironment [
	"Bind in anEnvironment a class BaselineOf<aName>, built without being installed, whose baseline: method declares aString"

	| baselineClass |
	baselineClass := (BaselineOf << ('BaselineOf' , aName) asSymbol)
		                 environment: anEnvironment;
		                 build.
	baselineClass
		compile: ('baseline: spec
	<baseline>
	spec for: #common do: [ {1} ]' format: { aString })
		classified: #baselines
		withStamp: nil
		notifying: nil
		logSource: false.
	anEnvironment at: baselineClass name put: baselineClass
]

{ #category : 'fixtures' }
BslBaselineTestCase >> baselineMethodWith: aString [
	"The source of a baseline method declaring aString in a block for #common"

	^ 'baseline: spec
	<baseline>
	spec for: #common do: [ {1} ]' format: { aString }
]

{ #category : 'helpers' }
BslBaselineTestCase >> documentOnFileWithBaseline: aString [
	"A document read from the Tonel file of a baseline declaring aString for #common, in the src directory of a repository of a memory file system"

	^ self documentOnFileWithBaseline: aString packages: #(  )
]

{ #category : 'fixtures' }
BslBaselineTestCase >> documentOnFileWithBaseline: aString packages: aCollectionOfNames [
	"A document read from the Tonel file of a baseline declaring aString for #common, in the src directory of a repository of a memory file system that also has the Tonel packages aCollectionOfNames"

	| source file |
	source := FileSystem memory / 'repo' / 'src'.
	aCollectionOfNames do: [ :each |
		(source / each) ensureCreateDirectory.
		source / each / 'package.st' writeStreamDo: [ :stream |
			stream
				nextPutAll: 'Package { #name : ';
				print: each;
				nextPutAll: ' }' ] ].
	file := source / 'BaselineOfProbe' / 'BaselineOfProbe.class.st'.
	file parent ensureCreateDirectory.
	file writeStreamDo: [ :stream | stream nextPutAll: (self tonelWithMethods: { (self baselineMethodWith: aString) }) ].
	^ BslBaselineDocument onTonelFile: file
]

{ #category : 'fixtures' }
BslBaselineTestCase >> documentWithBaseline: aString [

	^ self documentWithMethods: { (self baselineMethodWith: aString) }
]

{ #category : 'fixtures' }
BslBaselineTestCase >> documentWithMethods: aCollectionOfSources [

	^ BslBaselineDocument onTonelString: (self tonelWithMethods: aCollectionOfSources)
]

{ #category : 'fixtures' }
BslBaselineTestCase >> fixtureTonel [
	"A Tonel file of a baseline with a helper method, a dependent project and platform specific blocks"

	^ 'Class {
	#name : ''BaselineOfBslFixture'',
	#superclass : ''BaselineOf'',
	#category : ''BaselineOfBslFixture'',
	#package : ''BaselineOfBslFixture''
}

{ #category : ''baselines'' }
BaselineOfBslFixture >> baseline: spec [

	<baseline>
	spec for: #common do: [
		self declareProjectsIn: spec.
		spec
			package: ''Fixture-Core'';
			package: ''Fixture-UI'' with: [ spec requires: #( ''Fixture-Core'' ''Clap'' ) ];
			package: ''Fixture-Tests'' with: [ spec requires: #( ''Fixture-Core'' ) ].
		spec
			group: ''Core'' with: #( ''Fixture-Core'' );
			group: ''default'' with: #( ''Core'' ''Fixture-UI'' ) ].
	spec for: #pharo do: [ spec package: ''Fixture-Pharo'' with: [ spec requires: #( ''Fixture-Core'' ) ] ].
	spec for: #''pharo9.x'' do: [ spec package: ''Fixture-Pharo9'' ].
	spec for: #( #gemstone #squeak ) do: [ spec package: ''Fixture-Other'' ]
]

{ #category : ''baselines'' }
BaselineOfBslFixture >> declareProjectsIn: spec [

	spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/clap-st:v1.0.0/src'' ]
]
'
]

{ #category : 'helpers' }
BslBaselineTestCase >> newBaselineEnvironment [
	"A private environment to bind baseline classes in, built without being installed: they leave no trace in the image"

	| environment |
	environment := SystemEnvironment new.
	environment codeChangeAnnouncer: Announcer new.
	environment at: #FixedLayout put: FixedLayout.
	environment at: #BaselineOf put: BaselineOf.
	^ environment
]

{ #category : 'fixtures' }
BslBaselineTestCase >> tonelWithMethods: aCollectionOfSources [
	"The Tonel file of BaselineOfProbe with the methods of aCollectionOfSources, each a plain method source whose first line is its selector pattern"

	^ BslBaselineDocument tonelNamed: 'BaselineOfProbe' withMethods: aCollectionOfSources
]
