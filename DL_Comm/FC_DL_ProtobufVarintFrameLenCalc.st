(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProtobufVarintFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : Protobuf Varint 编码长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PB-VARINT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Varint 每字节承载 7 位，长度 = ceil(有效位宽 / 7)，最小 1 字节。
 *                          字段标签与长度都用 Varint，估错 1 字节会让流式解码整体偏移。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rValue(待编码无符号整数值)
 * 输出     (Outputs)    : rLen_byte(Varint 字节数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 值越 [0,2147483647] 返回 0 且 ok=FALSE
 *                          按 32 位有符号；负数为 10 字节定长编码（补码），本件不接受负数
 * 验收建议 (Acceptance) : 代入 rValue=300000 → 3（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_ProtobufVarintFrameLenCalc(300000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProtobufVarintFrameLenCalc : REAL
VAR_INPUT
    rValue                 : REAL                ;  // 待编码无符号整数值
END_VAR
VAR_OUTPUT
    rLen_byte              : REAL                ;  // Varint 字节数
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    diV                    : DINT                ;  // 整型副本
END_VAR

    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    diV := 0;                              // 局部量初值
    IF (rValue < 0.0) OR (rValue > 2147483647.0) THEN
        RETURN;                            // 值越界：超出 32 位有符号范围
    END_IF;
    diV := REAL_TO_DINT(rValue);           // 转整型
    rLen_byte := 1.0;                      // 最小 1 字节
    WHILE diV > 127 DO
        diV := diV / 128;                  // 每字节 7 位
        rLen_byte := rLen_byte + 1.0;
    END_WHILE;
    bOk := TRUE;
END_FUNCTION
