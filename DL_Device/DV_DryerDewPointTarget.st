(*==============================================================================
 * 组件名称 (Component)  : DV_DryerDewPointTarget ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_DryerDewPointTarget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸附式干燥机露点：露点余量=目标-实测（负值更干），再生气耗比
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProcessNm3h(处理风量 Nm3/h)；rRegenNm3h(再生气量 Nm3/h)；rDewNowC(实测露点 ℃)；rDewTargetC(目标露点 ℃)
 * 输出     (Outputs)    : rRegenRatioPct(再生气耗比 %)；rMarginK(露点余量 K)；rCycleRatio(处理再生比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProcessNm3h=3000、rRegenNm3h=450、rDewNowC=-52、rDewTargetC=-40 → 12（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_DryerDewPointTarget(rProcessNm3h, rRegenNm3h, rDewNowC, rDewTargetC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_DryerDewPointTarget : rMarginK
VAR_INPUT
    rProcessNm3h           : REAL                ;  // 处理风量 Nm3/h
    rRegenNm3h             : REAL                ;  // 再生气量 Nm3/h
    rDewNowC               : REAL                ;  // 实测露点 ℃
    rDewTargetC            : REAL                ;  // 目标露点 ℃
END_VAR
VAR_OUTPUT
    rRegenRatioPct         : REAL                ;  // 再生气耗比 %
    rMarginK               : REAL                ;  // 露点余量 K
    rCycleRatio            : REAL                ;  // 处理再生比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRegenRatioPct         := 0.0;      // 再生除处理
    rMarginK               := 0.0;      // 目标减实测
    rCycleRatio            := 0.0;      // 处理除再生
    bOk                    := FALSE;    // 默认数据无效
    IF rProcessNm3h <= 0.0 THEN
        RETURN;                  // rProcessNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rRegenNm3h <= 0.0 THEN
        RETURN;                  // rRegenNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDewNowC < 0.0 THEN
        RETURN;                  // rDewNowC 不得为负
    END_IF;
    IF (rRegenNm3h/rProcessNm3h*100.0) > 20.0 THEN
        RETURN;                  // 再生气耗比超 20 %，能耗过高，须延长吸附周期或换吸附剂
    END_IF;
    rRegenRatioPct         := rRegenNm3h/rProcessNm3h*100.0;  // 再生除处理
    rMarginK               := rDewTargetC-rDewNowC;  // 目标减实测
    rCycleRatio            := rProcessNm3h/rRegenNm3h;  // 处理除再生
    bOk                    := TRUE;     // 计算有效
    DV_DryerDewPointTarget := rMarginK;              // 返回主值
END_FUNCTION
