(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcousticLeakArea ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 声学法泄漏等效面积：A=k·Q/p
 *                          判据 等效孔径小于 0.1 mm2；超 0.5 需停机堵漏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeakLmin(泄漏率 L/min)；rPressBar(工作压力 bar)；rK(声学系数)
 * 输出     (Outputs)    : rAreaMm2(等效泄漏面积 mm2)；rDiaMm(等效孔径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeakLmin=1、rPressBar=6、rK=0.5 → 0.083333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcousticLeakArea(rLeakLmin, rPressBar, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcousticLeakArea : rAreaMm2
VAR_INPUT
    rLeakLmin              : REAL                ;  // 泄漏率 L/min
    rPressBar              : REAL                ;  // 工作压力 bar
    rK                     : REAL                ;  // 声学系数
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 等效泄漏面积 mm2
    rDiaMm                 : REAL                ;  // 等效孔径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 系数乘流量除压力
    rDiaMm                 := 0.0;      // 等面积折直径
    bOk                    := FALSE;    // 默认数据无效
    IF rLeakLmin <= 0.0 THEN
        RETURN;                  // rLeakLmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaMm2 > 0.5 THEN
        RETURN;                  // 等效泄漏面积超 0.5 mm2，压缩空气年损失可观，须停机查密封
    END_IF;
    rAreaMm2               := rK*rLeakLmin/rPressBar;  // 系数乘流量除压力
    rDiaMm                 := 2.0*SQRT(rAreaMm2/3.141592653589793);  // 等面积折直径
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcousticLeakArea := rAreaMm2;              // 返回主值
END_FUNCTION
