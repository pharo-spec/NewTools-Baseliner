"
I am the superclass of the tests of the checks of level 2: I build fixture packages and classes in a private environment (nothing is installed in the image), and validate against its package organizer.

"
Class {
	#name : 'BslCodeTestCase',
	#superclass : 'BslCheckTestCase',
	#instVars : [
		'environment'
	],
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'testing' }
BslCodeTestCase class >> isAbstract [

	^ self = BslCodeTestCase
]

{ #category : 'fixtures' }
BslCodeTestCase >> codeDependencies [
	"The code dependencies between all the fixture packages"

	^ BslCodeDependencies onPackagesNamed: self organizer packageNames in: self organizer
]

{ #category : 'fixtures' }
BslCodeTestCase >> compile: aString in: aClassName [

	(environment at: aClassName)
		compile: aString
		classified: #fixture
		withStamp: nil
		notifying: nil
		logSource: false
]

{ #category : 'fixtures' }
BslCodeTestCase >> compile: aString in: aClassName extendedBy: aPackageName [
	"Compile aString as an extension method of aClassName from the package aPackageName"

	| class |
	class := environment at: aClassName.
	class
		compile: aString
		classified: '*' , aPackageName
		withStamp: nil
		notifying: nil
		logSource: false.
	(self definePackage: aPackageName) addMethod: class >> (OCParser parseMethod: aString) selector
]

{ #category : 'fixtures' }
BslCodeTestCase >> defineClass: aSymbol in: aPackageName [

	^ self defineClass: aSymbol superclass: #Object in: aPackageName
]

{ #category : 'fixtures' }
BslCodeTestCase >> defineClass: aSymbol superclass: aSuperclassName in: aPackageName [
	"A class built in my private environment and put in its package aPackageName: installed nowhere"

	| class |
	class := ((environment at: aSuperclassName) << aSymbol)
		         environment: environment;
		         package: aPackageName;
		         build.
	environment at: aSymbol put: class.
	(self definePackage: aPackageName) addClass: class.
	^ class
]

{ #category : 'fixtures' }
BslCodeTestCase >> definePackage: aString [

	^ self organizer ensurePackage: aString
]

{ #category : 'fixtures' }
BslCodeTestCase >> organizer [
	"The package organizer of the private environment holding the fixture packages"

	^ environment organization
]

{ #category : 'helpers' }
BslCodeTestCase >> reportOf: aDocument [
	"Validate at level 2, against the code of the fixture packages"

	^ (BslValidator on: aDocument)
		  checks: self checks;
		  packageOrganizer: self organizer;
		  validate
]

{ #category : 'running' }
BslCodeTestCase >> setUp [

	super setUp.
	environment := SystemEnvironment new.
	environment codeChangeAnnouncer: Announcer new.
	#( #Object #ProtoObject #FixedLayout ) do: [ :each | environment at: each put: (self class environment at: each) ]
]
