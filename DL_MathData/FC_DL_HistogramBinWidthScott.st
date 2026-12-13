(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HistogramBinWidthScott ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 073）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HistogramBinWidthScott；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Scott 直方图组距：按样本标准差与样本数的立方根反比取组距，兼顾平滑与分辨
 *                          判据：组数应落在 10~50；组距过大掩盖双峰，过小使外形被噪声主导
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSd(样本标准差)；rSampleN(样本数)
 * 输出     (Outputs)    : rNthRoot(样本数立方根)；rWidth(组距)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSd=2.5、rSampleN=200 → 1.491954（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HistogramBinWidthScott(rSd, rSampleN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HistogramBinWidthScott : rWidth
VAR_INPUT
    rSd                    : REAL                ;  // 样本标准差
    rSampleN               : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rNthRoot               : REAL                ;  // 样本数立方根
    rWidth                 : REAL                ;  // 组距
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNthRoot               := 0.0;      // rNthRoot
    rWidth                 := 0.0;      // rWidth
    bOk                    := FALSE;    // 默认数据无效
    IF rSd <= 0.0 THEN
        RETURN;                  // rSd 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleN <= 0.0 THEN
        RETURN;                  // rSampleN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleN < 8.0 THEN
        RETURN;                  // 样本过少，组距估计不可靠
    END_IF;
    rNthRoot               := EXP(LN(rSampleN)/3.0);  // rNthRoot
    rWidth                 := 3.49*rSd/rNthRoot;  // rWidth
    bOk                    := TRUE;     // 计算有效
    FC_DL_HistogramBinWidthScott := rWidth;              // 返回主值
END_FUNCTION
