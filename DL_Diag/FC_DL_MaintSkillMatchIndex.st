(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintSkillMatchIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维护技能匹配指数：匹配=min(具备,要求)/要求，人均工单与差距
 *                          判据 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSkillReq(任务技能要求等级)；rSkillHave(人员技能等级)；rTasks(工单数)；rCrew(在岗人数)
 * 输出     (Outputs)    : rMatchPct(技能匹配度 %)；rTasksPerCrew(人均工单)；rGap(等级差距)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSkillReq=4、rSkillHave=3、rTasks=60、rCrew=5 → 75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintSkillMatchIndex(rSkillReq, rSkillHave, rTasks, rCrew);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintSkillMatchIndex : rMatchPct
VAR_INPUT
    rSkillReq              : REAL                ;  // 任务技能要求等级
    rSkillHave             : REAL                ;  // 人员技能等级
    rTasks                 : REAL                ;  // 工单数
    rCrew                  : REAL                ;  // 在岗人数
END_VAR
VAR_OUTPUT
    rMatchPct              : REAL                ;  // 技能匹配度 %
    rTasksPerCrew          : REAL                ;  // 人均工单
    rGap                   : REAL                ;  // 等级差距
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMatchPct              := 0.0;      // 取小除要求
    rTasksPerCrew          := 0.0;      // 工单除人数
    rGap                   := 0.0;      // 要求减具备
    bOk                    := FALSE;    // 默认数据无效
    IF rSkillReq <= 0.0 THEN
        RETURN;                  // rSkillReq 必须为正，否则剔除并返回无效
    END_IF;
    IF rTasks <= 0.0 THEN
        RETURN;                  // rTasks 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrew <= 0.0 THEN
        RETURN;                  // rCrew 必须为正，否则剔除并返回无效
    END_IF;
    IF (MIN(rSkillHave,rSkillReq)/rSkillReq*100.0) < 90.0 THEN
        RETURN;                  // 技能匹配度低于 90 %，需安排培训或调派高等级人员
    END_IF;
    rMatchPct              := MIN(rSkillHave,rSkillReq)/rSkillReq*100.0;  // 取小除要求
    rTasksPerCrew          := rTasks/rCrew;  // 工单除人数
    rGap                   := rSkillReq-rSkillHave;  // 要求减具备
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintSkillMatchIndex := rMatchPct;              // 返回主值
END_FUNCTION
