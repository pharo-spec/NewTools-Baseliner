"
I am a Metacello baseline being read, validated and edited: the Monticello definitions of a `BaselineOf` class (its class definition and its methods), with the origin they were read from.

I never install nor run the baseline in the image: `MetacelloMVSBaselineSandbox` compiles my definitions into an anonymous subclass of `BaselineOf` (`baselineClass`), and `versionFor:` asks it the version spec it builds under a `BslProfile`. `profiles` answers the profiles a baseline is to be checked under: the current platform, then one per platform its `for:do:` blocks mention.

## Examples

```
BslBaselineDocument exampleMetacelloProfiles.
BslBaselineDocument exampleMetacelloCurrentVersion
```

## Design Rationale

- I keep the definitions, not a version spec: a version spec is resolved for one platform and loses the other `for:do:` blocks, the helper methods, the comments and the layout of the source. Edits are made on the source; the version spec is computed again when needed.
- A baseline read from a file or from the image goes through the same path (Monticello definitions, then the sandbox), so both are checked the same way and neither is installed.
- `onClass:` reads the definitions of an installed class: the class itself is neither run nor changed.

## Usage

1. Created by `onClass:` (an installed `BaselineOf`), `onTonelFile:` (a `.class.st` file) or `onTonelString:` (Tonel text, without origin). Each signals `BslInvalidBaseline` when the source has no class or no method with the `<baseline>` pragma.
2. Asked for its `selectors`, `sourceOf:`, `baselineSelector`, `mentionedAttributes`, `profiles`, and `versionFor:` a profile or `currentVersion`.
3. Changed by `apply:` a transformation (`BslTransformation`, the fixes of the findings and the actions of the Baseliner), and changed back by `undo`; `appliedTransformations` and `canUndo` tell what can be undone.
4. `unsavedChanges` answers the `BslMethodChange`s since it was read or last saved, and `save` writes them back to its `origin` (a `BslOrigin`), then empties its history: what is saved is no longer undone.

## Implementation Notes

- `baselineClass` and the declarations are computed once and cached: reading the sandbox compiles every method. `apply:` and `undo` replace my definitions and forget both, so they are read again from the new source.
- My history keeps the previous definitions of each applied transformation: undo restores them, it does not compute an inverse transformation.
- Only the instance side methods of the baseline class count (`methodDefinitions`); the extensions its package makes to other classes are left out, as the sandbox does.
- `mentionedAttributes` reads only literal attributes of `for:do:` (a symbol or an array of symbols).
"
Class {
	#name : 'BslBaselineDocument',
	#superclass : 'Object',
	#instVars : [
		'definitions',
		'origin',
		'baselineClass',
		'collector',
		'history',
		'savedDefinitions'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'private' }
BslBaselineDocument class >> baselineMethodDeclaring: aString [

	^ 'baseline: spec

	<baseline>
	spec for: #common do: [
		{1} ]' format: { aString }
]

{ #category : 'private' }
BslBaselineDocument class >> definitionsFromTonel: aString [

	^ [ TonelParser parseString: aString ]
		  on: TonelParseError
		  do: [ :error | BslInvalidBaseline signal: 'Not a Tonel file: ' , error messageText ]
]

{ #category : 'examples' }
BslBaselineDocument class >> exampleMetacelloCurrentVersion [
	"The version spec the baseline of Metacello builds on this platform: its packages, groups and projects"

	<example>
	^ self instanceMetacello currentVersion inspect
]

{ #category : 'examples' }
BslBaselineDocument class >> exampleMetacelloProfiles [
	"The profiles the baseline of Metacello is validated under"

	<example>
	^ self instanceMetacello profiles inspect
]

{ #category : 'instances' }
BslBaselineDocument class >> instanceMetacello [

	<sampleInstance>
	^ self onClass: BaselineOfMetacello
]

{ #category : 'instances' }
BslBaselineDocument class >> instanceWithProblems [

	<sampleInstance>
	^ self onTonelString: self tonelWithProblems
]

{ #category : 'instance creation' }
BslBaselineDocument class >> onClass: aClass [
	"A document on the BaselineOf class aClass of the image. The class itself is never run nor changed: the document reads its definitions as it would read a file"

	(aClass inheritsFrom: BaselineOf) ifFalse: [ BslInvalidBaseline signal: aClass name , ' is not a subclass of BaselineOf' ].
	^ self
		  onDefinitions:
		  { aClass asClassDefinition } , (aClass methods , aClass class methods collect: [ :each | each asMCMethodDefinition ])
		  origin: (BslClassOrigin baselineClass: aClass)
]

{ #category : 'instance creation' }
BslBaselineDocument class >> onCommonDeclarations: aString [
	"A document on a baseline BaselineOfExample whose baseline: method declares aString for #common"

	^ self onMethods: { (self baselineMethodDeclaring: aString) }
]

{ #category : 'instance creation' }
BslBaselineDocument class >> onCommonDeclarations: aString origin: anOrigin [
	"A document on a baseline whose baseline: method declares aString for #common, as if it were an edited version of the baseline of anOrigin: it has its name and its repository"

	| className |
	className := anOrigin baselineClass name.
	^ self
		  onDefinitions:
		  (self definitionsFromTonel: (self tonelNamed: className withMethods: { (self baselineMethodDeclaring: aString) }))
		  origin: anOrigin
]

{ #category : 'instance creation' }
BslBaselineDocument class >> onDefinitions: aCollection origin: anOrigin [
	"A document on the Monticello definitions of a BaselineOf class, read from anOrigin (nil when it was given as text)"

	^ self new
		  setDefinitions: aCollection origin: anOrigin;
		  yourself
]

{ #category : 'instance creation' }
BslBaselineDocument class >> onMethods: aCollectionOfSources [
	"A document on a baseline BaselineOfExample made of the methods of aCollectionOfSources, plain method sources"

	^ self onTonelString: (self tonelNamed: 'BaselineOfExample' withMethods: aCollectionOfSources)
]

{ #category : 'instance creation' }
BslBaselineDocument class >> onTonelFile: aFileReference [

	^ self onDefinitions: (self definitionsFromTonel: aFileReference contents) origin: (BslTonelFileOrigin file: aFileReference)
]

{ #category : 'instance creation' }
BslBaselineDocument class >> onTonelString: aString [
	"A document on source text: it comes from nowhere it could be saved back to"

	^ self onDefinitions: (self definitionsFromTonel: aString) origin: BslOrigin new
]

{ #category : 'private' }
BslBaselineDocument class >> tonelNamed: aClassName withMethods: aCollectionOfSources [
	"The Tonel file of the baseline class aClassName with the methods of aCollectionOfSources, each a plain method source whose first line is its selector pattern"

	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: 'Class {';
			  lf;
			  nextPutAll: ('	#name : ''{1}'',' format: { aClassName });
			  lf;
			  nextPutAll: '	#superclass : ''BaselineOf'',';
			  lf;
			  nextPutAll: ('	#category : ''{1}''' format: { aClassName });
			  lf;
			  nextPutAll: '}';
			  lf.
		  aCollectionOfSources do: [ :each |
			  | lines |
			  lines := each lines.
			  stream
				  lf;
				  nextPutAll: '{ #category : ''baselines'' }';
				  lf;
				  nextPutAll: aClassName;
				  nextPutAll: ' >> ';
				  nextPutAll: lines first;
				  nextPutAll: ' [';
				  lf.
			  lines allButFirstDo: [ :line |
				  stream
					  nextPutAll: line;
					  lf ].
			  stream
				  nextPutAll: ']';
				  lf ] ]
]

{ #category : 'private - demo' }
BslBaselineDocument class >> tonelWithProblems [
	"The Tonel file of a small baseline with one problem of most kinds the validator finds"

	^ 'Class {
	#name : ''BaselineOfDemo'',
	#superclass : ''BaselineOf'',
	#category : ''BaselineOfDemo''
}

{ #category : ''baselines'' }
BaselineOfDemo >> baseline: spec [
	<baseline>
	spec for: #common do: [
		spec author: ''me''.
		spec baseline: ''Bloc'' with: [ spec repository: ''github://pharo-graphics/Bloc:master/src'' ].
		spec package: ''Demo-Core'' with: [ spec requires: #( ''Demo-Model'' ) ].
		spec package: ''Demo-UI'' with: [
			spec
				requires: #( ''Demo-Core'' ''Bloc'' );
				postLoadDoIt: #registerTools ].
		spec group: ''Tests'' with: #(  ).
		spec group: ''default'' with: #( ''Demo-UI'' ) ]
]
' withUnixLineEndings
]

{ #category : 'editing' }
BslBaselineDocument >> appliedTransformations [
	"The transformations applied to me and not undone, the oldest first"

	^ self history collect: [ :each | each key ]
]

{ #category : 'editing' }
BslBaselineDocument >> apply: aTransformation [
	"Change my method sources as aTransformation says (changesIn:), and keep it in my history so that undo can take it back. The transformation signals an error, and nothing changes, when it does not apply"

	| changes |
	changes := aTransformation changesIn: self.
	self history addLast: aTransformation -> definitions.
	self setDefinitions: (definitions collect: [ :each | self definition: each changedBy: changes ])
]

{ #category : 'private' }
BslBaselineDocument >> attributesIn: aLiteral [
	"The first argument of a for:do: is one attribute or an array of them"

	^ aLiteral isSymbol
		  ifTrue: [ { aLiteral } ]
		  ifFalse: [ aLiteral ]
]

{ #category : 'reading' }
BslBaselineDocument >> baselineClass [
	"The baseline class compiled from my definitions by the sandbox: anonymous, installed nowhere"

	^ baselineClass ifNil: [ baselineClass := self sandbox baselineClass ]
]

{ #category : 'accessing' }
BslBaselineDocument >> baselineClassName [

	^ self classDefinition className asSymbol
]

{ #category : 'accessing' }
BslBaselineDocument >> baselineSelector [
	"The selector of the method with the <baseline> pragma, which the baseline constructor runs"

	^ (self methodDefinitions
		   detect: [ :each | (OCParser parseMethod: each source) hasPragmaNamed: #baseline ]
		   ifNone: [ BslInvalidBaseline signal: ('{1} has no method with the <baseline> pragma' format: { self baselineClassName }) ])
		  selector
]

{ #category : 'editing' }
BslBaselineDocument >> canUndo [

	^ self history isNotEmpty
]

{ #category : 'saving' }
BslBaselineDocument >> changedElementNames [
	"The names of the packages, groups and projects whose declarations differ from those read or last saved, the added ones included: what saving would change. A removed element is not named: it is no longer shown"

	| current saved |
	self hasUnsavedChanges ifFalse: [ ^ Set new ].
	current := self signaturesOf: self declarations.
	saved := self signaturesOf: self savedDocument declarations.
	^ (current keys select: [ :each | (current at: each) ~= (saved at: each ifAbsent: [ nil ]) ]) asSet
]

{ #category : 'accessing' }
BslBaselineDocument >> classDefinition [

	^ definitions detect: [ :each | each isClassDefinition ] ifNone: [ BslInvalidBaseline signal: 'The source defines no class' ]
]

{ #category : 'declarations' }
BslBaselineDocument >> collector [

	^ collector ifNil: [
		  collector := BslDeclarationCollector on: self.
		  collector collect.
		  collector ]
]

{ #category : 'reading' }
BslBaselineDocument >> currentVersion [

	^ self versionFor: BslProfile current
]

{ #category : 'declarations' }
BslBaselineDocument >> declarationMethods [
	"The baseline method and the helper methods it reaches: the methods that declare, unlike the methods the doits run"

	^ self collector declarationMethods
]

{ #category : 'declarations' }
BslBaselineDocument >> declarations [
	"The packages, groups and projects my baseline method declares (helpers included), in the order it declares them, with the for:do: blocks they are in"

	^ self collector declarations
]

{ #category : 'declarations' }
BslBaselineDocument >> declarationsIn: aProfile [

	^ self declarations select: [ :each | each appliesTo: aProfile ]
]

{ #category : 'declarations' }
BslBaselineDocument >> declarationsNamed: aString in: aProfile [

	^ (self declarationsIn: aProfile) select: [ :each | each name = aString ]
]

{ #category : 'private - editing' }
BslBaselineDocument >> definition: aDefinition changedBy: aCollectionOfChanges [
	"aDefinition, or a copy with the new source of the change of its method when there is one"

	(aDefinition isMethodDefinition and: [
		 aDefinition classIsMeta not and: [ aDefinition className = self classDefinition className ] ]) ifFalse: [ ^ aDefinition ].
	^ aCollectionOfChanges
		  detect: [ :each | each selector = aDefinition selector ]
		  ifFound: [ :change |
			  MCMethodDefinition
				  className: aDefinition className
				  classIsMeta: false
				  selector: aDefinition selector
				  category: aDefinition category
				  timeStamp: aDefinition timeStamp
				  source: change newSource ]
		  ifNone: [ aDefinition ]
]

{ #category : 'accessing' }
BslBaselineDocument >> definitions [

	^ definitions
]

{ #category : 'saving' }
BslBaselineDocument >> hasUnsavedChanges [

	^ self unsavedChanges isNotEmpty
]

{ #category : 'private - editing' }
BslBaselineDocument >> history [

	^ history ifNil: [ history := OrderedCollection new ]
]

{ #category : 'profiles' }
BslBaselineDocument >> mentionedAttributes [
	"The attributes of the for:do: blocks of my methods, in the order they are found. Only literal attributes are read: a symbol or an array of symbols"

	| attributes |
	attributes := self methodDefinitions flatCollect: [ :each |
		              ((OCParser parseMethod: each source) sendNodes select: [ :node |
			               node selector = #for:do: and: [ node arguments first isLiteralNode ] ]) flatCollect: [ :node |
			              self attributesIn: node arguments first value ] ].
	^ (attributes select: [ :each | each isSymbol ]) asOrderedCollection
		  removeDuplicates;
		  asArray
]

{ #category : 'accessing' }
BslBaselineDocument >> methodDefinitions [
	"The definitions of the instance side methods of the baseline class, without the extensions its package makes to other classes"

	^ self methodDefinitionsIn: definitions
]

{ #category : 'private' }
BslBaselineDocument >> methodDefinitionsIn: aCollectionOfDefinitions [
	"The definitions of aCollectionOfDefinitions that are instance side methods of my baseline class"

	| className |
	className := self classDefinition className.
	^ aCollectionOfDefinitions select: [ :each | each isMethodDefinition and: [ each className = className and: [ each classIsMeta not ] ] ]
]

{ #category : 'accessing' }
BslBaselineDocument >> origin [
	"Where I was read from, and where saving writes me back: a plain BslOrigin, which cannot save, when I was given as text"

	^ origin
]

{ #category : 'printing' }
BslBaselineDocument >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: self baselineClassName;
		nextPut: $)
]

{ #category : 'profiles' }
BslBaselineDocument >> profiles [
	"The current platform, then one profile per platform my for:do: blocks mention that the current platform does not cover"

	| current profiles |
	current := BslProfile current.
	profiles := OrderedCollection with: current.
	self mentionedAttributes do: [ :attribute |
		(current covers: attribute) ifFalse: [
			| profile |
			profile := BslProfile forAttribute: attribute.
			(profiles includes: profile) ifFalse: [ profiles add: profile ] ] ].
	^ profiles asArray
]

{ #category : 'reading' }
BslBaselineDocument >> sandbox [
	"The sandbox reading my definitions. A baseline asking where it is loaded from (packageRepositoryURLForSpec:) gets the repository of my origin, or an empty string when it is unknown, as BaselineOf answers when it is loaded from nowhere"

	^ MetacelloMVSBaselineSandbox onDefinitions: definitions repository: (origin repositoryDescription ifNil: [ '' ])
]

{ #category : 'saving' }
BslBaselineDocument >> save [
	"Write my unsaved changes back to my origin, and end my history: what is saved is no longer undone. Signals BslCannotSave, and saves nothing, when my origin cannot be written or changed since I read it"

	| changes |
	origin canSave ifFalse: [ BslCannotSave signal: 'The baseline was given as text: there is nowhere to save it' ].
	changes := self unsavedChanges.
	changes ifEmpty: [ ^ self ].
	origin save: changes of: self.
	savedDefinitions := definitions.
	self history removeAll
]

{ #category : 'saving' }
BslBaselineDocument >> savedDocument [
	"A document on my sources as read or last saved, from my origin: the baseline without my unsaved changes"

	^ self class onDefinitions: savedDefinitions origin: origin
]

{ #category : 'accessing' }
BslBaselineDocument >> selectors [

	^ self methodDefinitions collect: [ :each | each selector ]
]

{ #category : 'private - editing' }
BslBaselineDocument >> setDefinitions: aCollection [
	"Take aCollection as my definitions, and forget what I read from the previous ones: the sandbox class and the declarations are read again from the new source when asked"

	definitions := aCollection asArray.
	baselineClass := nil.
	collector := nil
]

{ #category : 'initialization' }
BslBaselineDocument >> setDefinitions: aCollection origin: anOrigin [

	definitions := aCollection asArray.
	savedDefinitions := definitions.
	origin := anOrigin.
	self classDefinition.
	self baselineSelector
]

{ #category : 'private - saving' }
BslBaselineDocument >> signaturesOf: someDeclarations [
	"For each name declared, its declarations as texts comparing equal when they declare the same thing: where, for which attributes, and the formatted code, so that a method reformatted by a transformation does not change them"

	^ (someDeclarations groupedBy: [ :each | each name ]) collect: [ :declarations |
		  declarations
			  collect: [ :each |
				  {
					  each selector.
					  each attributeLevels.
					  each node formattedCode } ]
			  as: Array ]
]

{ #category : 'accessing' }
BslBaselineDocument >> sourceOf: aSelector [

	^ (self methodDefinitions detect: [ :each | each selector = aSelector ] ifNone: [ NotFound signalFor: aSelector ]) source
]

{ #category : 'editing' }
BslBaselineDocument >> undo [
	"Take back the last transformation applied; do nothing when there is none"

	self canUndo ifFalse: [ ^ self ].
	self setDefinitions: self history removeLast value
]

{ #category : 'saving' }
BslBaselineDocument >> unsavedChanges [
	"One BslMethodChange per method whose source differs from the one read or last saved, in the order of my methods"

	| saved |
	saved := self methodDefinitionsIn: savedDefinitions.
	^ self methodDefinitions
		  collect: [ :each |
			  | old |
			  old := saved detect: [ :definition | definition selector = each selector ].
			  BslMethodChange selector: each selector oldSource: old source newSource: each source ]
		  thenReject: [ :each | each oldSource = each newSource ]
]

{ #category : 'reading' }
BslBaselineDocument >> versionFor: aProfile [
	"The version spec my baseline method builds under aProfile"

	^ aProfile versionOf: self baselineClass
]
