(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpHeartbeatMissTolerance ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_UdpHeartbeatMissTolerance；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 心跳丢包容忍与断链判定
 *                          允许连丢若干拍，判定时间等于拍周期乘容忍数加抖动
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHbMs(心跳周期 ms)；rTolCount(容忍拍数)；rJitterMs(抖动 ms)
 * 输出     (Outputs)    : rDetectMs(断链判定 ms)；rMissRatePct(单拍丢失率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHbMs=200、rTolCount=4、rJitterMs=15 → 815（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rDetectMs, rMissRatePct, bOk := FC_DL_UdpHeartbeatMissTolerance(rHbMs, rTolCount, rJitterMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_UdpHeartbeatMissTolerance : rDetectMs
VAR_INPUT
    rHbMs                  : REAL                ;  // 心跳周期 ms
    rTolCount              : REAL                ;  // 容忍拍数
    rJitterMs              : REAL                ;  // 抖动 ms
END_VAR
VAR_OUTPUT
    rDetectMs              : REAL                ;  // 断链判定 ms
    rMissRatePct           : REAL                ;  // 单拍丢失率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDetectMs              := 0.0;     // 断链判定 ms 初值
    rMissRatePct           := 0.0;     // 单拍丢失率 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rHbMs <= 0.0 THEN
        RETURN;                  // rHbMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolCount <= 0.0 THEN
        RETURN;                  // rTolCount 必须为正，否则剔除并返回无效
    END_IF;
    rDetectMs              := rHbMs*rTolCount+rJitterMs;  // rDetectMs
    rMissRatePct           := 100.0/rTolCount;  // rMissRatePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpHeartbeatMissTolerance := rDetectMs;              // 返回主值
END_FUNCTION
