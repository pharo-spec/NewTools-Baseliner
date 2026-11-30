"
I contribute the styles of the Baseliner (`StBaselinerPresenter`) to the stylesheet of the Pharo application (`StPharoApplication`), in which the Baseliner and its release window open.

## Examples

```
StBaselinerStyleContributor instanceDefault
```

## Design Rationale

- The colors of the Baseliner are named styles rather than colors in its code, as Spec wants (a presenter does not read the Morphic theme): `baselinerDependency`, the background of a project of another baseline shown by Dependents, which cannot be edited (the light background of the palette of the theme, through `SpStyleEnvironmentColorVariable`, so it follows a change of theme), and `baselinerChanged`, the label of an element changed since the baseline was read or saved.
- A tree cannot give a style to a row: `StBaselinerPresenter>>drawStyleNamed:` reads the properties of these styles from the stylesheet of its application for its color blocks. In an application without my styles, the rows keep the usual colors.

## Usage

1. `StPharoMorphicConfiguration>>newStyleSheet` creates me, as every applicable `StPharoStyleContributor`, and adds my `styleSheetContribution` to the stylesheet of the Pharo application.
2. That stylesheet is built once: my class-side `initialize` builds it again when my package is loaded.
"
Class {
	#name : 'StBaselinerStyleContributor',
	#superclass : 'StPharoStyleContributor',
	#category : 'NewTools-Baseliner-UI',
	#package : 'NewTools-Baseliner-UI'
}

{ #category : 'class initialization' }
StBaselinerStyleContributor class >> initialize [
	"The Pharo application builds its stylesheet once: build it again so that it gets my styles"

	StPharoApplication current resetConfiguration
]

{ #category : 'instances' }
StBaselinerStyleContributor class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'styles' }
StBaselinerStyleContributor >> styleSheetContribution [
	"The styles of the Baseliner. baselinerDependency: a project of another baseline (Dependents), not editable, on the light background of the palette of the theme. baselinerChanged: the label of an element changed since the baseline was read or saved, in orange, which reads on light and dark themes alike"

	^ SpStyle newApplication
		  addClass: 'baselinerDependency' with: [ :class |
			  class addPropertyDrawWith: [ :draw |
				  draw backgroundColor: (SpStyleEnvironmentColorVariable new
					   name: 'lightBackground';
					   yourself) ] ];
		  addClass: 'baselinerChanged' with: [ :class | class addPropertyDrawWith: [ :draw | draw color: Color orange ] ];
		  yourself
]
