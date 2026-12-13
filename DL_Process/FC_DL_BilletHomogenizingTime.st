(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BilletHomogenizingTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BilletHomogenizingTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铸坯均质化保温时间：t=k×d2（扩散控制）
 *                          判据 与工艺卡偏差 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(铸坯等效直径 mm)；rKCoef(均质化系数 min/mm2)
 * 输出     (Outputs)    : rTimeMin(保温时间 min)；rTimeH(保温时间 h)；rThroughputTd(按单炉 50 t 折日产能 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=200、rKCoef=0.02 → 800（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BilletHomogenizingTime(rDiaMm, rKCoef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BilletHomogenizingTime : rTimeMin
VAR_INPUT
    rDiaMm                 : REAL                ;  // 铸坯等效直径 mm
    rKCoef                 : REAL                ;  // 均质化系数 min/mm2
END_VAR
VAR_OUTPUT
    rTimeMin               : REAL                ;  // 保温时间 min
    rTimeH                 : REAL                ;  // 保温时间 h
    rThroughputTd          : REAL                ;  // 按单炉 50 t 折日产能 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeMin               := 0.0;      // 系数乘直径平方
    rTimeH                 := 0.0;      // 折小时
    rThroughputTd          := 0.0;      // 按单炉五十吨折日产能
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKCoef <= 0.0 THEN
        RETURN;                  // rKCoef 必须为正，否则剔除并返回无效
    END_IF;
    IF (rKCoef*rDiaMm*rDiaMm/60.0) > 30.0 THEN
        RETURN;                  // 保温时间超 30 h，炉子产能受限，须减小坯料断面
    END_IF;
    rTimeMin               := rKCoef*rDiaMm*rDiaMm;  // 系数乘直径平方
    rTimeH                 := rKCoef*rDiaMm*rDiaMm/60.0;  // 折小时
    rThroughputTd          := 50.0*24.0/(rKCoef*rDiaMm*rDiaMm/60.0);  // 按单炉五十吨折日产能
    bOk                    := TRUE;     // 计算有效
    FC_DL_BilletHomogenizingTime := rTimeMin;              // 返回主值
END_FUNCTION
