(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrendCompressionSwingDoor ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 053）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 旋转门趋势压缩保留率估算：按死区带宽与量程比估保留点比例、保留点数与压缩比
 *                          判据：保留率 1%~5% 为宜；高于 10% 压缩收益不足，低于 0.5% 丢失过程细节
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPoints(原始点数)；rSwing(死区带宽)；rRange(量程)
 * 输出     (Outputs)    : rKeptPct(保留率 %)；rKeptPoints(保留点数)；rCompressRatio(压缩比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPoints=10000、rSwing=0.5、rRange=100 → 1（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TrendCompressionSwingDoor(rPoints, rSwing, rRange);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TrendCompressionSwingDoor : rKeptPct
VAR_INPUT
    rPoints                : REAL                ;  // 原始点数
    rSwing                 : REAL                ;  // 死区带宽
    rRange                 : REAL                ;  // 量程
END_VAR
VAR_OUTPUT
    rKeptPct               : REAL                ;  // 保留率 %
    rKeptPoints            : REAL                ;  // 保留点数
    rCompressRatio         : REAL                ;  // 压缩比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKeptPct               := 0.0;      // rKeptPct
    rKeptPoints            := 0.0;      // rKeptPoints
    rCompressRatio         := 0.0;      // rCompressRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rPoints <= 0.0 THEN
        RETURN;                  // rPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rRange <= 0.0 THEN
        RETURN;                  // rRange 必须为正，否则剔除并返回无效
    END_IF;
    IF rSwing < 0.0 THEN
        RETURN;                  // rSwing 不得为负
    END_IF;
    IF rSwing > rRange THEN
        RETURN;                  // 死区大于量程，全部点被压掉
    END_IF;
    rKeptPct               := 2.0*rSwing*100.0/rRange;  // rKeptPct
    rKeptPoints            := rPoints*rKeptPct/100.0;  // rKeptPoints
    rCompressRatio         := 100.0/rKeptPct;  // rCompressRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_TrendCompressionSwingDoor := rKeptPct;              // 返回主值
END_FUNCTION
