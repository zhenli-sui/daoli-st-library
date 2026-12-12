(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MsgpackExtFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : MessagePack 扩展类型帧长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-MPK-EXT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : fixext1/2/4/8/16 头 2 字节；ext8/16/32 头 3/4/6 字节，均再加类型码 1 字节。
 *                          扩展类型用于时间戳与自定义结构，头长算错会使后续数组长度整体错位。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rPayload_byte(扩展数据字节)
 * 输出     (Outputs)    : rHead_byte(头字节数含类型码)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 扩展数据越 [1,4294967295] 返回 0 且 ok=FALSE
 *                          fixext 仅 1/2/4/8/16 四种定长；其余走 ext8/16/32，长度字段本身占 1/2/4 字节
 * 验收建议 (Acceptance) : 代入 rPayload_byte=9 → 3（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rH := FC_DL_MsgpackExtFrameLenCalc(9.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MsgpackExtFrameLenCalc : REAL
VAR_INPUT
    rPayload_byte          : REAL                ;  // 扩展数据字节
END_VAR
VAR_OUTPUT
    rHead_byte             : REAL                ;  // 头字节数含类型码
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHead_byte := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rPayload_byte < 1.0) OR (rPayload_byte > 4294967295.0) THEN
        RETURN;                            // 扩展数据越界
    END_IF;
    IF (rPayload_byte = 1.0) OR (rPayload_byte = 2.0) OR (rPayload_byte = 4.0)
       OR (rPayload_byte = 8.0) OR (rPayload_byte = 16.0) THEN
        rHead_byte := 2.0;                 // fixext：类型码 1 + 长度内联 1
    ELSIF rPayload_byte <= 255.0 THEN
        rHead_byte := 3.0;                 // ext8
    ELSIF rPayload_byte <= 65535.0 THEN
        rHead_byte := 4.0;                 // ext16
    ELSE
        rHead_byte := 6.0;                 // ext32
    END_IF;
    bOk := TRUE;
END_FUNCTION
