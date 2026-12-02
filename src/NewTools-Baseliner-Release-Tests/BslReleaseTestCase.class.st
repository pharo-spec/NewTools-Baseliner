"
I am the common superclass of the tests of a release: a recorded repository access (`BslRecordedRepositoryAccess`), and helpers recording projects (their history, tags and baselines) and building a release tree whose root depends on them.
"
Class {
	#name : 'BslReleaseTestCase',
	#superclass : 'TestCase',
	#instVars : [
		'access',
		'tree'
	],
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'testing' }
BslReleaseTestCase class >> isAbstract [

	^ self == BslReleaseTestCase
]

{ #category : 'helpers' }
BslReleaseTestCase >> baselineOf: aProjectName declaring: aString [

	^ BslBaselineDocument
		  tonelNamed: 'BaselineOf' , aProjectName
		  withMethods: { (BslBaselineDocument baselineMethodDeclaring: ('spec package: ''{1}-Core''. {2}' format: {
			    aProjectName.
			    aString })) }
]

{ #category : 'helpers' }
BslReleaseTestCase >> clapNeedingRelease [
	"Clap: two commits after v1.0.0, depending on nothing"

	self
		project: 'Clap'
		commits: #( 'First' 'Fix the parser' 'Add an option' )
		tags: { ('v1.0.0' -> 1) }
		declaring: ''
]

{ #category : 'helpers' }
BslReleaseTestCase >> clapOnCommander [
	"Root depends on Clap, which depends on Commander; both need a release"

	self commanderNeedingRelease.
	self
		project: 'Clap'
		commits: #( 'First' 'Fix the parser' 'Add an option' )
		tags: { ('v1.0.0' -> 1) }
		declaring: (self pin: 'Commander' at: 'v2.0.0').
	tree := self treeDeclaring: (self pin: 'Clap' at: 'v1.0.0')
]

{ #category : 'helpers' }
BslReleaseTestCase >> commanderNeedingRelease [
	"Commander: one commit after v2.0.0, depending on nothing"

	self
		project: 'Commander'
		commits: #( 'First' 'Fix the help' )
		tags: { ('v2.0.0' -> 1) }
		declaring: ''
]

{ #category : 'helpers' }
BslReleaseTestCase >> pin: aProjectName at: aTagName [
	"The declaration of a well-behaved dependency on aProjectName, pinned to aTagName, in the main form project:with:"

	^ 'spec project: ''{1}'' with: [ spec className: ''BaselineOf{1}''; repository: ''{2}:{3}/src'' ].' format: {
		  aProjectName.
		  (self urlOf: aProjectName).
		  aTagName }
]

{ #category : 'helpers' }
BslReleaseTestCase >> project: aProjectName commits: subjectLines tags: tagIndexes declaring: aString [
	"Record aProjectName: its history, its tags (tag name -> index of its commit) and its baseline, the same at its head and at every tag"

	| url baseline |
	url := self urlOf: aProjectName.
	baseline := self baselineOf: aProjectName declaring: aString.
	access repository: url commits: subjectLines.
	tagIndexes do: [ :each |
		access repository: url tag: each key at: each value.
		access repository: url baseline: baseline at: each key ].
	access repository: url baseline: baseline
]

{ #category : 'helpers' }
BslReleaseTestCase >> release: aProjectName [

	tree selectForRelease: (tree nodeNamed: aProjectName)
]

{ #category : 'helpers' }
BslReleaseTestCase >> rootDeclaring: aString [
	"The root document, the baseline of Root, recorded as released as v1.0.0 with nothing after"

	self
		project: 'Root'
		commits: #( 'First' )
		tags: { ('v1.0.0' -> 1) }
		declaring: aString.
	^ BslBaselineDocument onTonelString: (self baselineOf: 'Root' declaring: aString)
]

{ #category : 'running' }
BslReleaseTestCase >> setUp [

	super setUp.
	access := BslRecordedRepositoryAccess new
]

{ #category : 'helpers' }
BslReleaseTestCase >> treeDeclaring: aString [

	^ self treeOn: (self rootDeclaring: aString)
]

{ #category : 'helpers' }
BslReleaseTestCase >> treeOn: aDocument [

	^ (BslReleaseTree on: aDocument projectUrl: (self urlOf: 'Root') access: access)
		  build;
		  yourself
]

{ #category : 'helpers' }
BslReleaseTestCase >> urlOf: aProjectName [

	^ 'github://pharo-contributions/' , aProjectName
]
