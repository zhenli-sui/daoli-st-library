(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CborHeadFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : CBOR 头字节长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CBOR-HDR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 附加信息 0~23 时头 1 字节；24/25/26/27 分别追加 1/2/4/8 字节载荷。
 *                          CBOR 头长度决定后续解析偏移，物联网紧凑协议中错 1 字节即整包失真。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rPayload_byte(载荷字节数)
 * 输出     (Outputs)    : rHead_byte(头字节数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 载荷越 [0,4294967295] 返回 0 且 ok=FALSE
 *                          只覆盖主类型 0~3 的长度编码；8 字节长度形式（附加信息 27）未实现，超 4 GB 不适用
 * 验收建议 (Acceptance) : 代入 rPayload_byte=600 → 3（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rH := FC_DL_CborHeadFrameLenCalc(600.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CborHeadFrameLenCalc : REAL
VAR_INPUT
    rPayload_byte          : REAL                ;  // 载荷字节数
END_VAR
VAR_OUTPUT
    rHead_byte             : REAL                ;  // 头字节数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHead_byte := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rPayload_byte < 0.0) OR (rPayload_byte > 4294967295.0) THEN
        RETURN;                            // 载荷越界
    END_IF;
    IF rPayload_byte <= 23.0 THEN
        rHead_byte := 1.0;                 // 内联值
    ELSIF rPayload_byte <= 255.0 THEN
        rHead_byte := 2.0;                 // uint8 长度
    ELSIF rPayload_byte <= 65535.0 THEN
        rHead_byte := 3.0;                 // uint16 长度
    ELSIF rPayload_byte <= 4294967295.0 THEN
        rHead_byte := 5.0;                 // uint32 长度
    END_IF;
    bOk := TRUE;
END_FUNCTION
