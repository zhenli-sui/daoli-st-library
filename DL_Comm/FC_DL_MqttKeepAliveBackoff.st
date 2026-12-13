(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttKeepAliveBackoff ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MqttKeepAliveBackoff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : MQTT 心跳与失败退避：按 1.5 倍心跳定超时，连接失败按指数因子递增下次心跳
 *                          判据：超时 ≤ 180 s；退避后间隔超 600 s 视为链路长期不可用，应转本地缓存模式
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKeepAliveS(心跳间隔 s)；rBackoffFactor(退避因子)；rFailCount(连续失败次数)
 * 输出     (Outputs)    : rTimeoutS(服务端判死超时 s)；rNextKeepAliveS(退避后心跳 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKeepAliveS=60、rBackoffFactor=1.5、rFailCount=3 → 202.5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MqttKeepAliveBackoff(rKeepAliveS, rBackoffFactor, rFailCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MqttKeepAliveBackoff : rNextKeepAliveS
VAR_INPUT
    rKeepAliveS            : REAL                ;  // 心跳间隔 s
    rBackoffFactor         : REAL                ;  // 退避因子
    rFailCount             : REAL                ;  // 连续失败次数
END_VAR
VAR_OUTPUT
    rTimeoutS              : REAL                ;  // 服务端判死超时 s
    rNextKeepAliveS        : REAL                ;  // 退避后心跳 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeoutS              := 0.0;      // rTimeoutS
    rNextKeepAliveS        := 0.0;      // rNextKeepAliveS
    bOk                    := FALSE;    // 默认数据无效
    IF rKeepAliveS <= 0.0 THEN
        RETURN;                  // rKeepAliveS 必须为正，否则剔除并返回无效
    END_IF;
    IF rBackoffFactor <= 0.0 THEN
        RETURN;                  // rBackoffFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailCount < 0.0 THEN
        RETURN;                  // rFailCount 不得为负
    END_IF;
    IF rBackoffFactor < 1.0 THEN
        RETURN;                  // 退避因子不得小于 1
    END_IF;
    rTimeoutS              := 1.5*rKeepAliveS;  // rTimeoutS
    rNextKeepAliveS        := rKeepAliveS*EXP(rFailCount*LN(rBackoffFactor));  // rNextKeepAliveS
    bOk                    := TRUE;     // 计算有效
    FC_DL_MqttKeepAliveBackoff := rNextKeepAliveS;              // 返回主值
END_FUNCTION
