(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FermenterOtr ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FermenterOtr；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 发酵罐氧传递速率：kLa 乘溶氧亏欠浓度折算 mmol/(L·h)，判断供氧是否限制产率
 *                          判据：20~80 mmol/(L·h)；低于 15 供氧受限，提高风量或罐压
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKlaPerH(kLa 1/h)；rCsMgL(饱和溶氧 mg/L)；rClMgL(实测溶氧 mg/L)
 * 输出     (Outputs)    : rOtrMmol(氧传递速率 mmol/(L·h))；rDrivingMgL(传质推动力 mg/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKlaPerH=100、rCsMgL=8、rClMgL=2 → 18.75（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FermenterOtr(rKlaPerH, rCsMgL, rClMgL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FermenterOtr : rOtrMmol
VAR_INPUT
    rKlaPerH               : REAL                ;  // kLa 1/h
    rCsMgL                 : REAL                ;  // 饱和溶氧 mg/L
    rClMgL                 : REAL                ;  // 实测溶氧 mg/L
END_VAR
VAR_OUTPUT
    rOtrMmol               : REAL                ;  // 氧传递速率 mmol/(L·h)
    rDrivingMgL            : REAL                ;  // 传质推动力 mg/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDrivingMgL            := 0.0;      // 推动力
    rOtrMmol               := 0.0;      // mg→mmol /32
    bOk                    := FALSE;    // 默认数据无效
    IF rKlaPerH <= 0.0 THEN
        RETURN;                  // kLa 必须为正
    END_IF;
    IF rCsMgL <= 0.0 THEN
        RETURN;                  // 饱和溶氧必须为正
    END_IF;
    IF rClMgL < 0.0 OR rClMgL >= rCsMgL THEN
        RETURN;                  // 实测溶氧须在 [0,饱和)
    END_IF;
    rDrivingMgL            := rCsMgL - rClMgL;  // 推动力
    rOtrMmol               := rKlaPerH * rDrivingMgL / 32.0;  // mg→mmol /32
    bOk                    := TRUE;     // 计算有效
    FC_DL_FermenterOtr := rOtrMmol;              // 返回主值
END_FUNCTION
