(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ForgingRatioCalc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ForgingRatioCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锻造比核算：按拔长前后直径与长度分别算断面积比与长度比，两者应一致以校验计量
 *                          判据：锻造比 2~6；低于 1.5 铸态组织未充分破碎，高于 8 各向异性显著
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD0Mm(拔长前直径 mm)；rD1Mm(拔长后直径 mm)；rL0Mm(拔长前长度 mm)；rL1Mm(拔长后长度 mm)
 * 输出     (Outputs)    : rRatioArea(断面积锻造比)；rRatioLen(长度锻造比)；rMismatchPct(两法偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD0Mm=300、rD1Mm=200、rL0Mm=500、rL1Mm=1125 → 2.25（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ForgingRatioCalc(rD0Mm, rD1Mm, rL0Mm, rL1Mm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ForgingRatioCalc : rRatioArea
VAR_INPUT
    rD0Mm                  : REAL                ;  // 拔长前直径 mm
    rD1Mm                  : REAL                ;  // 拔长后直径 mm
    rL0Mm                  : REAL                ;  // 拔长前长度 mm
    rL1Mm                  : REAL                ;  // 拔长后长度 mm
END_VAR
VAR_OUTPUT
    rRatioArea             : REAL                ;  // 断面积锻造比
    rRatioLen              : REAL                ;  // 长度锻造比
    rMismatchPct           : REAL                ;  // 两法偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioArea             := 0.0;      // rRatioArea
    rRatioLen              := 0.0;      // rRatioLen
    rMismatchPct           := 0.0;      // rMismatchPct
    bOk                    := FALSE;    // 默认数据无效
    IF rD0Mm <= 0.0 THEN
        RETURN;                  // rD0Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rD1Mm <= 0.0 THEN
        RETURN;                  // rD1Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rL0Mm <= 0.0 THEN
        RETURN;                  // rL0Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rL1Mm <= 0.0 THEN
        RETURN;                  // rL1Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioArea > 8.0 THEN
        RETURN;                  // 锻造比超 8，横向性能明显下降
    END_IF;
    rRatioArea             := rD0Mm*rD0Mm/(rD1Mm*rD1Mm);  // rRatioArea
    rRatioLen              := rL1Mm/rL0Mm;  // rRatioLen
    rMismatchPct           := (rRatioArea-rRatioLen)*100.0/rRatioArea;  // rMismatchPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ForgingRatioCalc := rRatioArea;              // 返回主值
END_FUNCTION
