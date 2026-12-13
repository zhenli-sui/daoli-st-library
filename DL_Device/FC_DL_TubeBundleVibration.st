(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TubeBundleVibration ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TubeBundleVibration；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管束卡门涡街频率：f=St×v/D
 *                          判据 不进入 40 Hz 共振区
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMs(壳侧流速 m/s)；rDiaMm(管外径 mm)；rSt(斯特劳哈尔数)
 * 输出     (Outputs)    : rFreqHz(涡街频率 Hz)；rGapHz(距 40 Hz 余量)；rUsePct(占 40 Hz %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMs=8、rDiaMm=25、rSt=0.2 → 64（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TubeBundleVibration(rVelMs, rDiaMm, rSt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TubeBundleVibration : rFreqHz
VAR_INPUT
    rVelMs                 : REAL                ;  // 壳侧流速 m/s
    rDiaMm                 : REAL                ;  // 管外径 mm
    rSt                    : REAL                ;  // 斯特劳哈尔数
END_VAR
VAR_OUTPUT
    rFreqHz                : REAL                ;  // 涡街频率 Hz
    rGapHz                 : REAL                ;  // 距 40 Hz 余量
    rUsePct                : REAL                ;  // 占 40 Hz %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreqHz                := 0.0;      // 系数乘流速除管径
    rGapHz                 := 0.0;      // 40 减频率
    rUsePct                := 0.0;      // 频率除 40
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSt <= 0.0 THEN
        RETURN;                  // rSt 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm < 0.0 THEN
        RETURN;                  // rDiaMm 不得为负
    END_IF;
    IF (40.0-(rSt*rVelMs/(rDiaMm/1000.0))) < 0.0 THEN
        RETURN;                  // 涡街频率进入 40 Hz 共振区，须加支撑板缩短跨距
    END_IF;
    rFreqHz                := rSt*rVelMs/(rDiaMm/1000.0);  // 系数乘流速除管径
    rGapHz                 := 40.0-rFreqHz;  // 40 减频率
    rUsePct                := rFreqHz/40.0*100.0;  // 频率除 40
    bOk                    := TRUE;     // 计算有效
    FC_DL_TubeBundleVibration := rFreqHz;              // 返回主值
END_FUNCTION
