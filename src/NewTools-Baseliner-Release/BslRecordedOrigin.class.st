"
I am the origin of a baseline read from a `BslRecordedRepositoryAccess`: saving records the whole baseline again, as a Tonel file, at the head of my repository in that access. See `BslOrigin`.

## Examples

```
BslRecordedOrigin instanceOfClap
```

## Usage

Created by `BslRecordedRepositoryAccess>>baselineDocumentNamed:of:`; written to by `BslBaselineDocument>>applyAll:`, sent by `BslPinStep>>runWith:`.
"
Class {
	#name : 'BslRecordedOrigin',
	#superclass : 'BslOrigin',
	#instVars : [
		'access',
		'projectUrl'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instance creation' }
BslRecordedOrigin class >> access: aRecordedAccess projectUrl: aProjectUrl [

	^ self new
		  setAccess: aRecordedAccess projectUrl: aProjectUrl;
		  yourself
]

{ #category : 'instances' }
BslRecordedOrigin class >> instanceOfClap [
	"Where the baseline of a recorded Clap is saved"

	<sampleInstance>
	^ self access: BslRecordedRepositoryAccess instanceClap projectUrl: 'github://pharo-contributions/Clap'
]

{ #category : 'saving' }
BslRecordedOrigin >> canSave [

	^ true
]

{ #category : 'saving' }
BslRecordedOrigin >> description [

	^ 'the recorded baseline of ' , projectUrl
]

{ #category : 'saving' }
BslRecordedOrigin >> save: aCollectionOfChanges of: aDocument [
	"Record the whole baseline of aDocument, as a Tonel file, at the head of my repository"

	access
		saveBaseline: (BslBaselineDocument
			 tonelNamed: aDocument baselineClassName
			 withMethods: (aDocument methodDefinitions collect: [ :each | each source ]))
		named: aDocument baselineClassName
		of: projectUrl
]

{ #category : 'initialization' }
BslRecordedOrigin >> setAccess: aRecordedAccess projectUrl: aProjectUrl [

	access := aRecordedAccess.
	projectUrl := aProjectUrl
]
