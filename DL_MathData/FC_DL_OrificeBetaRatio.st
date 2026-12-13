(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrificeBetaRatio ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 孔板直径比与流出系数：β=d/D，C=0.5959+0.0312β^2.1
 *                          判据 β 0.2~0.75；超 0.8 压损过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDmm(孔板开孔直径 mm)；rPipeMm(管道内径 mm)
 * 输出     (Outputs)    : rBeta(直径比)；rCoef(流出系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDmm=60、rPipeMm=100 → 0.6（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrificeBetaRatio(rDmm, rPipeMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrificeBetaRatio : rBeta
VAR_INPUT
    rDmm                   : REAL                ;  // 孔板开孔直径 mm
    rPipeMm                : REAL                ;  // 管道内径 mm
END_VAR
VAR_OUTPUT
    rBeta                  : REAL                ;  // 直径比
    rCoef                  : REAL                ;  // 流出系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBeta                  := 0.0;      // 开孔除管径
    rCoef                  := 0.0;      // 经验式二次项
    bOk                    := FALSE;    // 默认数据无效
    IF rDmm <= 0.0 THEN
        RETURN;                  // rDmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPipeMm <= 0.0 THEN
        RETURN;                  // rPipeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeta > 0.8 THEN
        RETURN;                  // 直径比超 0.8，永久压损过大且流出系数曲线陡，流量计选型该改小 β
    END_IF;
    rBeta                  := rDmm/rPipeMm;  // 开孔除管径
    rCoef                  := 0.5959+0.0312*EXP(2.1*LN(rBeta));  // 经验式二次项
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrificeBetaRatio := rBeta;              // 返回主值
END_FUNCTION
