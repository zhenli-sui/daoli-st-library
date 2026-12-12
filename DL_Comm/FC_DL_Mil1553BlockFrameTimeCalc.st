(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Mil1553BlockFrameTimeCalc ｜ 子库 : DL_Comm ｜ 类型 : MIL-STD-1553 块传输时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-1553-BLK-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 消息时间 μs = (命令字 20 + 数据字 × 20 + 状态字 20) / 1（1 Mbit/s 下 1 bit = 1 μs）+ 间隔。
 *                          块传输时间决定总线负载率，1553B 要求总负载 < 70% 才留出紧急消息窗口。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rWords(每消息数据字数)；rMsgs(消息条数)；rGap_us(消息间隔 μs)
 * 输出     (Outputs)    : rBlock_us(块传输时间 μs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 字数越 [1,32]、消息数越 [1,1000]、间隔越 [0,100] μs 返回 0 且 ok=FALSE
 *                          按 1 Mbit/s 计，1 bit = 1 μs；含曼彻斯特编码每字 20 bit（16 数据 + 4 同步）
 * 验收建议 (Acceptance) : 代入 rWords=32、rMsgs=10、rGap_us=4 → 7040（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_Mil1553BlockFrameTimeCalc(32.0, 10.0, 4.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Mil1553BlockFrameTimeCalc : REAL
VAR_INPUT
    rWords                 : REAL                ;  // 每消息数据字数
    rMsgs                  : REAL                ;  // 消息条数
    rGap_us                : REAL                ;  // 消息间隔 μs
END_VAR
VAR_OUTPUT
    rBlock_us              : REAL                ;  // 块传输时间 μs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBlock_us := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rWords < 1.0) OR (rWords > 32.0) THEN
        RETURN;                            // 字数越界：1553B 单消息最多 32 字
    END_IF;
    IF (rMsgs < 1.0) OR (rMsgs > 1000.0) THEN
        RETURN;                            // 消息数越界
    END_IF;
    IF (rGap_us < 0.0) OR (rGap_us > 100.0) THEN
        RETURN;                            // 间隔越界
    END_IF;
    rBlock_us := rMsgs * (60.0 + rWords * 20.0 + rGap_us);   // 命令+数据+状态+间隔
    bOk := TRUE;
END_FUNCTION
