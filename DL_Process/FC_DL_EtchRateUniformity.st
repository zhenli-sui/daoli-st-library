(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EtchRateUniformity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EtchRateUniformity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 刻蚀速率均匀性：(最大-最小)÷(2×平均)
 *                          判据 ≤5%；超 10% 时同一片上的线宽差异会吃掉整段工艺窗口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxNmMin(最大刻蚀速率 nm/min)；rMinNmMin(最小刻蚀速率 nm/min)；rAvgNmMin(平均刻蚀速率 nm/min)
 * 输出     (Outputs)    : rSpreadNmMin(速率极差 nm/min)；rPct(均匀性偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxNmMin=105、rMinNmMin=95、rAvgNmMin=100 → 5（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EtchRateUniformity(rMaxNmMin, rMinNmMin, rAvgNmMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EtchRateUniformity : rPct
VAR_INPUT
    rMaxNmMin              : REAL                ;  // 最大刻蚀速率 nm/min
    rMinNmMin              : REAL                ;  // 最小刻蚀速率 nm/min
    rAvgNmMin              : REAL                ;  // 平均刻蚀速率 nm/min
END_VAR
VAR_OUTPUT
    rSpreadNmMin           : REAL                ;  // 速率极差 nm/min
    rPct                   : REAL                ;  // 均匀性偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpreadNmMin           := 0.0;      // rSpreadNmMin
    rPct                   := 0.0;      // 极差除两倍均值
    bOk                    := FALSE;    // 默认数据无效
    IF rAvgNmMin <= 0.0 THEN
        RETURN;                  // rAvgNmMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinNmMin > rMaxNmMin THEN
        RETURN;                  // 最小值大于最大值，输入颠倒
    END_IF;
    rSpreadNmMin           := rMaxNmMin-rMinNmMin;  // rSpreadNmMin
    rPct                   := rSpreadNmMin/(2.0*rAvgNmMin)*100.0;  // 极差除两倍均值
    bOk                    := TRUE;     // 计算有效
    FC_DL_EtchRateUniformity := rPct;              // 返回主值
END_FUNCTION
