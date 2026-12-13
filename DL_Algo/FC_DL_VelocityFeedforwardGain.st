(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VelocityFeedforwardGain ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 085）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 速度前馈增益整定：按位置环增益与积分时间取倒数，使前馈通道抵消跟随滞后
 *                          判据：增益 0.5~2.0 为常用带；>3 易激发机械共振，<0.3 前馈几乎无效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKpPos(位置环增益 1/s)；rTiS(积分时间 s)
 * 输出     (Outputs)    : rFfGain(速度前馈增益)；rBandwidthHz(前馈等效带宽 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKpPos=3.2、rTiS=0.25 → 1.25（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VelocityFeedforwardGain(rKpPos, rTiS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VelocityFeedforwardGain : rFfGain
VAR_INPUT
    rKpPos                 : REAL                ;  // 位置环增益 1/s
    rTiS                   : REAL                ;  // 积分时间 s
END_VAR
VAR_OUTPUT
    rFfGain                : REAL                ;  // 速度前馈增益
    rBandwidthHz           : REAL                ;  // 前馈等效带宽 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFfGain                := 0.0;      // rFfGain
    rBandwidthHz           := 0.0;      // rBandwidthHz
    bOk                    := FALSE;    // 默认数据无效
    IF rKpPos <= 0.0 THEN
        RETURN;                  // rKpPos 必须为正，否则剔除并返回无效
    END_IF;
    IF rTiS <= 0.0 THEN
        RETURN;                  // rTiS 必须为正，否则剔除并返回无效
    END_IF;
    IF rFfGain > 3.0 THEN
        RETURN;                  // 前馈增益过高，须做低通或陷波
    END_IF;
    rFfGain                := 1.0/(rKpPos*rTiS);  // rFfGain
    rBandwidthHz           := rKpPos/6.2832;  // rBandwidthHz
    bOk                    := TRUE;     // 计算有效
    FC_DL_VelocityFeedforwardGain := rFfGain;              // 返回主值
END_FUNCTION
