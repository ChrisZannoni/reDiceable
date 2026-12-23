#pragma once
#include <QObject>
#include <QJsonObject>
#include <QJsonArray>
#include <QVariantMap>
#include <QVariantList>
#include <QTimer>
#include <QHash>
#include <QList>

class QThread;

class CharacterState : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap character READ character NOTIFY changed)
    Q_PROPERTY(QVariantMap turn READ turn NOTIFY turnChanged)
    Q_PROPERTY(QVariantMap spellcasting READ spellcasting NOTIFY changed)
    Q_PROPERTY(QVariantMap defenses READ defenses NOTIFY changed)
    Q_PROPERTY(QVariantMap restSession READ restSession NOTIFY restChanged)
    Q_PROPERTY(QString restError READ restError NOTIFY restChanged)
    Q_PROPERTY(QVariantList featureEntries READ featureEntries NOTIFY changed)
    Q_PROPERTY(QVariantList characters READ characters NOTIFY charactersChanged)
    Q_PROPERTY(QVariantList creationDrafts READ creationDrafts NOTIFY creationDraftsChanged)
    Q_PROPERTY(bool hasCharacter READ hasCharacter NOTIFY charactersChanged)
    Q_PROPERTY(QVariantList typedNotesPages READ typedNotesPages NOTIFY typedNotesChanged)
    Q_PROPERTY(bool typedNotesOnNav READ typedNotesOnNav NOTIFY settingsChanged)
    Q_PROPERTY(QString notesOnNav READ notesOnNav NOTIFY settingsChanged)
    Q_PROPERTY(QString defaultNotesPaper READ defaultNotesPaper NOTIFY settingsChanged)
    Q_PROPERTY(QVariantMap screenRefresh READ screenRefresh NOTIFY refreshSettingsChanged)
    Q_PROPERTY(QString appTheme READ appTheme NOTIFY appThemeChanged)
    Q_PROPERTY(QString nativeNotebookName READ nativeNotebookName NOTIFY changed)
    Q_PROPERTY(QString activeCharacterId READ activeCharacterId NOTIFY charactersChanged)
    Q_PROPERTY(QString characterError READ characterError NOTIFY charactersChanged)
    Q_PROPERTY(QVariantList creationClasses READ creationClasses CONSTANT)
    Q_PROPERTY(int undoCount READ undoCount NOTIFY undoChanged)
    Q_PROPERTY(QVariantMap lastAction READ lastAction NOTIFY actionChanged)
    Q_PROPERTY(QVariantMap currency READ currency NOTIFY currencyChanged)
    Q_PROPERTY(QVariantMap carrying READ carrying NOTIFY carryingChanged)
    Q_PROPERTY(QString savePath READ savePath CONSTANT)
    Q_PROPERTY(QVariantList library READ library NOTIFY libraryChanged)
    Q_PROPERTY(QString libraryPageDirectory READ libraryPageDirectory CONSTANT)
    Q_PROPERTY(QVariantList warlockProgression READ warlockProgression CONSTANT)
    Q_PROPERTY(QVariantMap classLevelingGuide READ classLevelingGuide NOTIFY guideChanged)
public:
    explicit CharacterState(QObject *parent = nullptr);
    CharacterState(const QString &dataDirectory,QObject *parent);
    ~CharacterState() override;
    int undoCount() const { return m_undoStates.size(); }
    QVariantMap lastAction() const { return {{"message",m_data.value("log").toString("Ready")},{"roll",m_data.value("lastRoll").toObject().toVariantMap()}}; }
    Q_INVOKABLE void undoLastAction();
    Q_INVOKABLE int referencePage(const QString &name, const QString &kind) const;
    QVariantList featureEntries() const;
    QVariantList characters() const;
    QVariantList creationDrafts() const;
    Q_INVOKABLE QVariantMap creationDraft(const QString &id) const;
    Q_INVOKABLE QString saveCreationDraft(const QString &id, const QString &json, int step, int pageIndex);
    Q_INVOKABLE bool deleteCreationDraft(const QString &id, const QString &confirmation);
    bool hasCharacter() const { return !activeCharacterId().isEmpty(); }
    QString activeCharacterId() const { return m_data.value("characterId").toString(); }
    QString characterError() const { return m_characterError; }
    QVariantList creationClasses() const { return m_creationClasses.toVariantList(); }
    Q_INVOKABLE bool switchCharacter(const QString &id);
    Q_INVOKABLE bool createCharacter(const QString &json);
    Q_INVOKABLE bool deleteCharacter(const QString &id, const QString &confirmation);
    Q_INVOKABLE bool saveFeatureRecord(int index, const QString &json);
    Q_INVOKABLE bool saveProfileSection(const QString &section, const QString &json);
    Q_INVOKABLE void beginInkStroke() { m_inkWriting=true; m_inkSaveTimer.stop(); }
    Q_INVOKABLE void flushInk();
    QVariantMap currency() const { return m_data.value("currency").toObject().toVariantMap(); }
    QVariantMap carrying() const;
    Q_INVOKABLE void setCarryingSettings(double multiplier, double extraWeight, bool useCustomLimit, double customLimit, bool includeCoins);
    Q_INVOKABLE void adjustCurrency(const QString &coin, int delta);
    Q_INVOKABLE void inspectNativeNotes();
    QString nativeNotebookName() const;
    Q_INVOKABLE bool nativeNotebookExists() const;
    Q_INVOKABLE bool legacyNativeNotebookExists() const;
    Q_INVOKABLE bool openNativeNotes(bool legacy = false);
    QVariantMap character() const { return m_data.toVariantMap(); }
    QVariantMap turn() const { return m_data.value("turn").toObject().toVariantMap(); }
    QString savePath() const;
    QVariantList library() const { return m_library.toVariantList(); }
    QString libraryPageDirectory() const;
    QVariantList warlockProgression() const { return m_progression.toVariantList(); }
    QVariantMap classLevelingGuide() const;
    Q_INVOKABLE void setGuideClass(const QString &name);
    Q_INVOKABLE void setGuideSubclass(const QString &name);
    Q_INVOKABLE bool saveLevelResources(const QString &json);
    Q_INVOKABLE void setGuideTargetLevel(int level);
    Q_INVOKABLE void setGuideStepDone(int level, const QString &stepId, bool done);
    Q_INVOKABLE void resetGuideSteps(int level);
    Q_INVOKABLE void finishGuidedLevel(int level);
    Q_INVOKABLE QVariantList searchLibrary(const QString &query, const QString &category) const;
    Q_INVOKABLE bool importLibrary();
    Q_INVOKABLE QVariantList catalogEntries(const QString &kind, const QString &query, const QString &className, int maxLevel) const;
    Q_INVOKABLE QVariantMap catalogEntry(const QString &id) const;
    Q_INVOKABLE QVariantMap startingPackages() const;
    Q_INVOKABLE QVariantMap spellCreationGuide(const QString &className, int level) const;
    Q_INVOKABLE bool addCatalogEntry(const QString &id, int quantity = 1);
    QJsonObject catalogObject(const QString &id) const;
    bool applyCreationCatalog(const QJsonObject &draft, QJsonObject &data, QString &error) const;
    Q_INVOKABLE void upsertInventory(int index, const QString &name, int qty, double weight, const QString &category, const QString &description);
    Q_INVOKABLE bool deleteInventory(int index);
    Q_INVOKABLE void changeInventoryQty(int index, int delta);
    Q_INVOKABLE void toggleEquip(int index);
    Q_INVOKABLE void toggleEquipHand(int index, const QString &hand);
    Q_INVOKABLE void setArmorTraining(const QString &category, bool trained);
    Q_INVOKABLE QVariantMap standardItemRules(const QString &name, const QString &slot) const;
    Q_INVOKABLE bool upsertEquipment(int index, const QString &itemJson);
    Q_INVOKABLE void rollEquipmentAttack(int index);
    Q_INVOKABLE void rollEquipmentDamage(int index, bool extraOnly = false);
    Q_INVOKABLE void rollEquipmentLightAttack(int index);
    Q_INVOKABLE void rollEquipmentLightDamage(int index);
    Q_INVOKABLE void setCurrency(const QString &coin, int qty);
    Q_INVOKABLE void upsertSpell(int index, const QString &name, int level, const QString &time, const QString &range, const QString &duration, const QString &source, const QString &casting, bool concentration);
    Q_INVOKABLE void deleteSpell(int index);
    QVariantMap defenses() const;
    Q_INVOKABLE bool saveDefenseAdjustments(int acAdjustment, int abilitySaveAdjustment = 0);
    Q_INVOKABLE void rollSavingThrow(int index, int mode = 0, int kind = 0);
    Q_INVOKABLE void rollDeathSavingThrow(int mode = 0);
    QVariantMap spellcasting() const;
    Q_INVOKABLE QVariantMap spellcastingForSpell(int index) const;
    Q_INVOKABLE QVariantMap spellItemRules(const QString &name) const;
    Q_INVOKABLE QVariantMap previewSpellcasting(const QString &json) const;
    Q_INVOKABLE bool saveSpellcasting(const QString &json);
    Q_INVOKABLE bool saveSpellItem(int index, const QString &json);
    Q_INVOKABLE bool setProficiencyOverride(bool enabled, int value);
    Q_INVOKABLE bool setSkillTraining(int index, int rank);
    Q_INVOKABLE bool setSaveTraining(int index, bool proficient);
    Q_INVOKABLE void setLevel(int level);
    Q_INVOKABLE void setStat(const QString &key, int value);
    Q_INVOKABLE void setAbility(int index, int score);
    Q_INVOKABLE void addFeature(const QString &feature);
    Q_INVOKABLE void removeFeature(int index);
    Q_INVOKABLE void upsertAttack(int index, const QString &name, int hit, const QString &damage, const QString &type, const QString &extra, const QString &extraType = QString());
    Q_INVOKABLE void deleteAttack(int index);
    Q_INVOKABLE void addInkPage();
    Q_INVOKABLE void deleteInkPage(int index);
    Q_INVOKABLE void saveInkPage(int index, const QString &title, const QString &strokesJson);
    Q_INVOKABLE QString inkPageStrokes(int index);
    Q_INVOKABLE void setInkPageTitle(int index,const QString &title);
    Q_INVOKABLE void appendInkStroke(int index,const QString &title,const QString &json);
    Q_INVOKABLE void applyInkEdits(int index,const QString &title,const QString &json);


    Q_INVOKABLE void damage(int amount);
    Q_INVOKABLE void heal(int amount);
    Q_INVOKABLE void changeTempHp(int amount);
    Q_INVOKABLE void applyBlessing();
    Q_INVOKABLE void spendPact();
    Q_INVOKABLE void restorePact();
    Q_INVOKABLE void useResource(int index);
    Q_INVOKABLE void toggleCondition(const QString &name);
    Q_INVOKABLE void changeDeathSave(bool success, int delta);
    Q_INVOKABLE void clearConcentration();
    QVariantMap restSession() const { return m_restDraft.toVariantMap(); }
    QString restError() const { return m_restError; }
    Q_INVOKABLE bool setExhaustion(int level, bool recoveryBlocked = false);
    Q_INVOKABLE bool beginRest(bool longRest);
    Q_INVOKABLE void cancelRest();
    Q_INVOKABLE bool stageRestHitDice(const QString &pools);
    Q_INVOKABLE bool rollRestHitDie(int index, int manualRoll = -1);
    Q_INVOKABLE bool stageRestVitals(int normalMaxHP, const QString &scoresJson);
    Q_INVOKABLE QVariantMap previewRest(const QString &choicesJson) const;
    Q_INVOKABLE bool completeRest(const QString &choicesJson);
    Q_INVOKABLE bool canCastRitual(int index) const;
    Q_INVOKABLE void castRitual(int index);
    Q_INVOKABLE void shortRest();
    Q_INVOKABLE void longRest();
    Q_INVOKABLE bool manualDice() const { return m_data.value("manualDice").toBool(); }
    Q_INVOKABLE void setManualDice(bool enabled);
    Q_INVOKABLE QString itemCost(const QString &name) const;
    Q_INVOKABLE void rollD20(int bonus, int mode = 0);
    Q_INVOKABLE void rollDie(int sides);
    Q_INVOKABLE void rollAttack(int index);
    Q_INVOKABLE void rollDamage(int index);
    Q_INVOKABLE void rollExtraDamage(int index);
    Q_INVOKABLE void castSpell(int index, bool freeCast = false);
    Q_INVOKABLE void nextTurn();
    Q_INVOKABLE void endBattle();
    Q_INVOKABLE void rollInitiative();
    Q_INVOKABLE void useBonusAction(const QString &label);
    Q_INVOKABLE void hurlProduceFlame();
    Q_INVOKABLE void endProduceFlame();

    QVariantList typedNotesPages() const { return m_data.value("typedNotesPages").toArray().toVariantList(); }
    QVariantMap screenRefresh() const;
    QString appTheme() const;
    Q_INVOKABLE bool setAppTheme(const QString &name);
    Q_INVOKABLE bool setScreenRefresh(const QString &mode,int interval,bool manual);
    QString notesOnNav() const;
    QString defaultNotesPaper() const;
    Q_INVOKABLE bool setDefaultNotesPaper(const QString &mode);
    bool typedNotesOnNav() const { return notesOnNav()=="typed"; }
    Q_INVOKABLE bool setNotesOnNav(const QString &mode);
    Q_INVOKABLE bool setTypedNotesOnNav(bool enabled);
    Q_INVOKABLE QString addTypedPage();
    Q_INVOKABLE bool saveTypedPage(const QString &id,const QString &title,const QString &text);
    Q_INVOKABLE void setNotes(const QString &notes);
    Q_INVOKABLE void setInfo(const QString &name, const QString &classLevel);
    Q_INVOKABLE bool importFromFile();
    Q_INVOKABLE bool exportToFile();
signals:
    void guideChanged();
    void turnChanged();
    void typedNotesChanged();
    void settingsChanged();
    void refreshSettingsChanged();
    void appThemeChanged();
    void restChanged();
    void charactersChanged();
    void creationDraftsChanged();
    void characterSwitched();
    void currencyChanged();
    void undoChanged();
    void actionChanged();
    void carryingChanged();
    void changed();
    void libraryChanged();
private:
    void finishGuide(const QString &message);
    QTimer m_inkSaveTimer;
    QTimer m_currencySaveTimer;
    QTimer m_rollSaveTimer;
    bool m_rollChangedCharacter = false;
    bool m_inkPending = false;
    bool m_inkWriting = false;
    bool m_inkSaveInFlight = false;
    QThread *m_inkSaveWorker=nullptr;
    Q_SLOT void autosaveInk();
    void scheduleInkSave();
    QString m_inkCacheKey;
    QJsonArray m_inkCacheStrokes;
    int m_inkCacheBytes=2;
    QJsonObject m_data;
    QJsonObject m_preferences;
    void normalizeTypedNotes();
    QJsonObject m_actionState;
    QList<QJsonObject> m_undoStates;
    mutable QString m_classIdentityKey;
    mutable QString m_resolvedClass;
    mutable QHash<QString,int> m_referencePages;
    enum class ChangeScope { ActionOnly, TurnOnly, Character };
    ChangeScope recordAction(bool force = false);
    QJsonArray m_library;
    QJsonObject m_itemCosts;
    QJsonObject m_featureCatalog;
    QJsonArray m_referenceFeatures;
    QJsonArray m_progression;
    QJsonObject m_levelingCatalog;
    QString characterClass() const;
    QString guideClass() const;
    QString guideSubclass() const;
    QString guideKey() const;
    QJsonObject levelRow(int level) const;
    QVariantList levelSteps(int level) const;
    bool guideStepDone(int level,const QString &id) const;
    bool canFinishGuidedLevel(int level) const;
    QJsonArray m_creationClasses;
    QJsonObject m_restDraft, m_restSnapshot;
    QString m_restError;
    int multiclassLevel(const QString &identity) const;
    void normalizeProficiency();
    void normalizeSpellcasting();
    void normalizeMagicEquipment();
    QString magicItemEligibility(const QJsonObject &item,const QJsonObject &rules) const;
    QJsonObject itemDefenseBonuses() const;
    void applyItemSaveBonuses(int bonus);
    QVariantMap spellcastingNumbers(const QString &ability,const QString &cls,const QJsonObject &previewSettings = {}) const;
    void initializeSpellcasting(const QJsonObject &draft,QJsonObject &data) const;
    void normalizeRecoveryState();
    QJsonObject buildRestResult(const QJsonObject &choices, QString &error) const;
    bool restFailure(const QString &error);
    QString m_characterError;
    QString m_path;
    bool save(bool notifyCharacters = true);
    bool activateCharacter(const QJsonObject &data);
    bool characterFailure(const QString &message);
    QString nativeNotebookId(const QString &title) const;
    QString characterNotebookId() const;
    QString legacyNotebookId() const;
    bool savePreferences(const QJsonObject &preferences);
    void normalizeEquipment(bool legacy);
    void refreshArmorClass();
    int equippedWeaponHit(const QJsonObject &item) const;
    mutable QJsonArray m_rollDice;
    void finish(const QString &message = {}, const QJsonObject &roll = {});
    void finishRoll(const QString &message, int total, int kept = -1, const QString &label = "TOTAL", int secondary = -1);
    int rollExpression(const QString &expr, QString &breakdown, const QString &damageType = QString());
    int rollOne(int faces) const;
};
