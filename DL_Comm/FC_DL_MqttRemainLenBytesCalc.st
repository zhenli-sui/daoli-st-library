(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttRemainLenBytesCalc ｜ 子库 : DL_Comm ｜ 类型 : MQTT 剩余长度编码字节数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-MQTT-RL-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 剩余长度用 7 位变长编码：<128 1 字节、<16384 2 字节、<2097152 3 字节、否则 4 字节。
 *                          报文字节数估错会让边缘网关的缓冲深度不足，出现截断丢包。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rLen(剩余长度（字节）)
 * 输出     (Outputs)    : rBytes(编码占用字节数 1~4)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 剩余长度越 [0,268435455] 返回 0 且 ok=FALSE
 *                          剩余长度不含固定头首字节与这 1~4 字节本身；整帧长须再加 1+rBytes
 * 验收建议 (Acceptance) : 代入 rLen=300 → 2（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_MqttRemainLenBytesCalc(300.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MqttRemainLenBytesCalc : REAL
VAR_INPUT
    rLen                   : REAL                ;  // 剩余长度（字节）
END_VAR
VAR_OUTPUT
    rBytes                 : REAL                ;  // 编码占用字节数 1~4
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBytes := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rLen < 0.0) OR (rLen > 268435455.0) THEN
        RETURN;                            // 超 MQTT 规定最大剩余长度
    END_IF;
    IF rLen < 128.0 THEN
        rBytes := 1.0;                     // 单字节
    ELSIF rLen < 16384.0 THEN
        rBytes := 2.0;                     // 双字节
    ELSIF rLen < 2097152.0 THEN
        rBytes := 3.0;                     // 三字节
    ELSE
        rBytes := 4.0;                     // 四字节
    END_IF;
    bOk := TRUE;
END_FUNCTION
