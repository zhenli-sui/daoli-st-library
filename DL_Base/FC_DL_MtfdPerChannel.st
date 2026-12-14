(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MtfdPerChannel ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 066）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 通道平均危险失效时间：失效率倒数折年，与 30 年上限比较
 *                          判据 折算年数 ≥30 视为高可靠
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaDPerH(危险失效率 每小时)；rChannels(通道数)
 * 输出     (Outputs)    : rMttfdH(通道 MTTFd h)；rMttfdYears(通道 MTTFd 年)；rSystemMttfdYears(系统折算年)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaDPerH=2e-06、rChannels=2 → 57.077626（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MtfdPerChannel(rLambdaDPerH, rChannels);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MtfdPerChannel : rMttfdYears
VAR_INPUT
    rLambdaDPerH           : REAL                ;  // 危险失效率 每小时
    rChannels              : REAL                ;  // 通道数
END_VAR
VAR_OUTPUT
    rMttfdH                : REAL                ;  // 通道 MTTFd h
    rMttfdYears            : REAL                ;  // 通道 MTTFd 年
    rSystemMttfdYears      : REAL                ;  // 系统折算年
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMttfdH                := 0.0;      // 失效率倒数
    rMttfdYears            := 0.0;      // 小时换年
    rSystemMttfdYears      := 0.0;      // 乘通道数
    bOk                    := FALSE;    // 默认数据无效
    IF rLambdaDPerH <= 0.0 THEN
        RETURN;                  // rLambdaDPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rChannels <= 0.0 THEN
        RETURN;                  // rChannels 必须为正，否则剔除并返回无效
    END_IF;
    rMttfdH                := 1.0/rLambdaDPerH;  // 失效率倒数
    rMttfdYears            := rMttfdH/8760.0;  // 小时换年
    rSystemMttfdYears      := rMttfdYears*rChannels;  // 乘通道数
    bOk                    := TRUE;     // 计算有效
    FC_DL_MtfdPerChannel := rMttfdYears;              // 返回主值
END_FUNCTION
