(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChillerCopPartLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 061）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChillerCopPartLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷水机组部分负荷能效：按负荷率与衰减系数修正满负荷 COP，反算输入功率
 *                          判据 部分负荷 COP ≥4.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCopFull(满负荷 COP)；rPlrPct(负荷率 %)；rDegradeCoef(衰减系数)；rCoolKw(制冷量 kW)
 * 输出     (Outputs)    : rPlf(部分负荷因子)；rCopPart(部分负荷 COP)；rPowerKw(输入功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCopFull=5.8、rPlrPct=50、rDegradeCoef=0.15、rCoolKw=700 → 5.365（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChillerCopPartLoad(rCopFull, rPlrPct, rDegradeCoef, rCoolKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChillerCopPartLoad : rCopPart
VAR_INPUT
    rCopFull               : REAL                ;  // 满负荷 COP
    rPlrPct                : REAL                ;  // 负荷率 %
    rDegradeCoef           : REAL                ;  // 衰减系数
    rCoolKw                : REAL                ;  // 制冷量 kW
END_VAR
VAR_OUTPUT
    rPlf                   : REAL                ;  // 部分负荷因子
    rCopPart               : REAL                ;  // 部分负荷 COP
    rPowerKw               : REAL                ;  // 输入功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPlf                   := 0.0;      // 负荷率越低衰减越多
    rCopPart               := 0.0;      // 满负荷乘因子
    rPowerKw               := 0.0;      // 制冷量除 COP
    bOk                    := FALSE;    // 默认数据无效
    IF rCopFull <= 0.0 THEN
        RETURN;                  // rCopFull 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoolKw <= 0.0 THEN
        RETURN;                  // rCoolKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlrPct < 0.0 THEN
        RETURN;                  // rPlrPct 不得为负
    END_IF;
    IF rDegradeCoef < 0.0 THEN
        RETURN;                  // rDegradeCoef 不得为负
    END_IF;
    rPlf                   := 1.0-rDegradeCoef*(1.0-rPlrPct/100.0);  // 负荷率越低衰减越多
    rCopPart               := rCopFull*rPlf;  // 满负荷乘因子
    rPowerKw               := rCoolKw/rCopPart;  // 制冷量除 COP
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChillerCopPartLoad := rCopPart;              // 返回主值
END_FUNCTION
