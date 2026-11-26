"
I am one declaration of a package, a group or a project in the source of a baseline: the message to the spec (`spec package: 'A' with: [ ... ]`), with the method it is in and the `for:` blocks around it.

`BslDeclarationCollector>>walk:in:` creates me while it walks the declaration methods of a `BslBaselineDocument`. The document answers me with `declarations`, `declarationsIn:` and `declarationsNamed:in:`; `BslValidationContext` uses me to locate findings, and the checks that read the source (conflicting kinds, unknown copy sources) use my kind, name and copy source.

## Examples

```
BslDeclaration exampleDeclarationsOfABaseline
```

## Design Rationale

- I come from the source, not from the version spec: the version spec is resolved for one profile and forgets where each element was declared, while the transformations must find every place where an element is declared.
- My attribute levels keep one collection per nested `for:` block. `appliesTo:` holds when the profile covers an attribute of every level, as the constructor does when it runs nested blocks.

## Usage

Instances are immutable once created.

## Invariants and Assumptions

- Only declarations with a literal name exist as instances (and a literal source for `project:copyFrom:with:`): a declaration with a computed name is skipped by the collector, and reported by `BslUnsupportedConstructCheck`.

"
Class {
	#name : 'BslDeclaration',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'name',
		'node',
		'selector',
		'attributeLevels',
		'copySource'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'examples' }
BslDeclaration class >> exampleDeclarationsOfABaseline [
	"The packages, groups and projects a small baseline declares, with the for: blocks they are in"

	<example>
	^ BslBaselineDocument instanceWithProblems declarations inspect
]

{ #category : 'instances' }
BslDeclaration class >> instancePackage [

	<sampleInstance>
	^ self
		  node: (OCParser parseExpression: 'spec package: ''Demo-Core'' with: [ spec requires: #( ''Demo-Model'' ) ]')
		  selector: #baseline:
		  attributeLevels: #( #( #common ) )
]

{ #category : 'accessing' }
BslDeclaration class >> kindsBySelector [
	"The messages of a baseline that declare a package, a group or a project, with the kind they declare: their first argument is the name declared"

	^ Dictionary new
		  at: #package: put: #package;
		  at: #package:with: put: #package;
		  at: #package:overrides: put: #package;
		  at: #group:with: put: #group;
		  at: #group:overrides: put: #group;
		  at: #baseline: put: #project;
		  at: #baseline:with: put: #project;
		  at: #project: put: #project;
		  at: #project:with: put: #project;
		  at: #project:overrides: put: #project;
		  at: #project:copyFrom:with: put: #project;
		  yourself
]

{ #category : 'instance creation' }
BslDeclaration class >> node: aMessageNode selector: aSelector attributeLevels: anArray [
	"The declaration made by aMessageNode, a message of kindsBySelector with a literal name, in the method aSelector"

	^ self new
		  setNode: aMessageNode selector: aSelector attributeLevels: anArray;
		  yourself
]

{ #category : 'accessing' }
BslDeclaration class >> obsoleteSelectors [
	"The messages MetacelloBaselineConstructor answers only with a notification that they do nothing"

	^ #( #author: #blessing: #description: #timestamp: #versionString: #configuration:with: #file: #operator: #value: #supplyingAnswers:
	     #for:version: )
]

{ #category : 'testing' }
BslDeclaration >> appliesTo: aProfile [
	"Whether the constructor runs me under aProfile: each for:do: block I am in has an attribute of aProfile"

	^ attributeLevels allSatisfy: [ :attributes | attributes anySatisfy: [ :each | aProfile covers: each ] ]
]

{ #category : 'accessing' }
BslDeclaration >> attributeLevels [
	"The attributes of the for:do: blocks I am declared in, from the outermost: one array per block"

	^ attributeLevels
]

{ #category : 'accessing' }
BslDeclaration >> copySource [
	"The name of the project I copy (project:copyFrom:with:), or nil"

	^ copySource
]

{ #category : 'testing' }
BslDeclaration >> isGroup [

	^ kind = #group
]

{ #category : 'testing' }
BslDeclaration >> isPackage [

	^ kind = #package
]

{ #category : 'testing' }
BslDeclaration >> isProject [

	^ kind = #project
]

{ #category : 'accessing' }
BslDeclaration >> kind [
	"#package, #group or #project"

	^ kind
]

{ #category : 'accessing' }
BslDeclaration >> location [

	^ BslSourceLocation selector: selector node: node
]

{ #category : 'accessing' }
BslDeclaration >> name [

	^ name
]

{ #category : 'accessing' }
BslDeclaration >> node [
	"The message node that declares me, in the method of my selector"

	^ node
]

{ #category : 'printing' }
BslDeclaration >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: kind;
		space;
		nextPutAll: name;
		nextPut: $)
]

{ #category : 'accessing' }
BslDeclaration >> selector [
	"The method that declares me: the baseline method or one of its helpers"

	^ selector
]

{ #category : 'accessing' }
BslDeclaration >> setNode: aMessageNode selector: aSelector attributeLevels: anArray [

	node := aMessageNode.
	selector := aSelector.
	attributeLevels := anArray.
	kind := self class kindsBySelector at: aMessageNode selector.
	name := aMessageNode arguments first value.
	aMessageNode selector = #project:copyFrom:with: ifTrue: [ copySource := aMessageNode arguments second value ]
]
