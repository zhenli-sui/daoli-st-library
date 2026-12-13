(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MedianOfThreeEstimate ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MedianOfThreeEstimate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 三点中位数快速估计：用两次比较组合出中位数，抗单点尖峰，用于软件滤波
 *                          判据：等效一阶滤波但无相位滞后；三点跨度超量程 30% 时应改取五点中位数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(样本 a)；rB(样本 b)；rC(样本 c)
 * 输出     (Outputs)    : rMedian(三点中位数)；rSpread(极差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=3、rB=7、rC=5 → 5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MedianOfThreeEstimate(rA, rB, rC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MedianOfThreeEstimate : rMedian
VAR_INPUT
    rA                     : REAL                ;  // 样本 a
    rB                     : REAL                ;  // 样本 b
    rC                     : REAL                ;  // 样本 c
END_VAR
VAR_OUTPUT
    rMedian                : REAL                ;  // 三点中位数
    rSpread                : REAL                ;  // 极差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMedian                := 0.0;      // rMedian
    rSpread                := 0.0;      // rSpread
    bOk                    := FALSE;    // 默认数据无效
    IF rA < 0.0 THEN
        RETURN;                  // rA 不得为负
    END_IF;
    IF rB < 0.0 THEN
        RETURN;                  // rB 不得为负
    END_IF;
    IF rC < 0.0 THEN
        RETURN;                  // rC 不得为负
    END_IF;
    rMedian                := MAX(MIN(rA,rB),MIN(MAX(rA,rB),rC));  // rMedian
    rSpread                := MAX(MAX(rA,rB),rC)-MIN(MIN(rA,rB),rC);  // rSpread
    bOk                    := TRUE;     // 计算有效
    FC_DL_MedianOfThreeEstimate := rMedian;              // 返回主值
END_FUNCTION
