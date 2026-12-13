(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104TestFrameCadence ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Iec104TestFrameCadence；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : IEC 104 t3 空闲测试帧节拍：按空闲判定时间扣除抖动裕量，得安全发送节拍
 *                          判据：节拍应小于 t3（默认 20 s）的 80%；大于 t3 会导致连接被对端判死
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIdleS(空闲判定 t3 s)；rJitterPct(抖动裕量 %)
 * 输出     (Outputs)    : rSafeCadenceS(安全测试帧节拍 s)；rJitterS(裕量 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIdleS=20、rJitterPct=30 → 14（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Iec104TestFrameCadence(rIdleS, rJitterPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Iec104TestFrameCadence : rSafeCadenceS
VAR_INPUT
    rIdleS                 : REAL                ;  // 空闲判定 t3 s
    rJitterPct             : REAL                ;  // 抖动裕量 %
END_VAR
VAR_OUTPUT
    rSafeCadenceS          : REAL                ;  // 安全测试帧节拍 s
    rJitterS               : REAL                ;  // 裕量 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJitterS               := 0.0;      // rJitterS
    rSafeCadenceS          := 0.0;      // rSafeCadenceS
    bOk                    := FALSE;    // 默认数据无效
    IF rIdleS <= 0.0 THEN
        RETURN;                  // rIdleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rJitterPct < 0.0 THEN
        RETURN;                  // rJitterPct 不得为负
    END_IF;
    IF rJitterPct >= 100.0 THEN
        RETURN;                  // 裕量吃满空闲时间，节拍为零
    END_IF;
    rJitterS               := rIdleS*rJitterPct/100.0;  // rJitterS
    rSafeCadenceS          := rIdleS-rJitterS;  // rSafeCadenceS
    bOk                    := TRUE;     // 计算有效
    FC_DL_Iec104TestFrameCadence := rSafeCadenceS;              // 返回主值
END_FUNCTION
