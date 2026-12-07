(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CRC32
 * 类型 (Type)           : FC（CRC-32/ISO-HDLC 逐位校验）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：CRC-32/ISO-HDLC（IEEE 802.3 多项式 16#04C11DB7 反射式 16#EDB88320，init/xorout 全 1）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 通信帧完整性校验（Modbus-TCP 载荷、固件块、文件块）；单帧 ≤256 字节
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : abyData 数据区（VAR_IN_OUT）；nLen 有效字节数 1..256；dwSeed 初值；FC_DL_CRC32 返回校验值；bValid 成功；wDiag 16#0001 长度非法
 * 设计约束 (Design)     : ① 逐位算法，不依赖查表，RAM 占用 0；② 反射式多项式右移；③ 结果与 init 全 1 前置、全 1 后置异或
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nLen               : INT ｜ 原文无注
// [IN   ] dwSeed             : DWORD := 16#FFFFFFFF ｜ 原文无注
// [INOUT] abyData            : ARRAY[0..255] OF BYTE ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : DWORD
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_CRC32(nLen := 1, dwSeed := 16#01, abyData := aRef, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CRC32 : DWORD
VAR_IN_OUT
    abyData : ARRAY[0..255] OF BYTE;
END_VAR
VAR_INPUT
    nLen   : INT;
    dwSeed : DWORD := 16#FFFFFFFF;
END_VAR
VAR_OUTPUT
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    dwCrc : DWORD;
    i     : INT;
    k     : INT;
END_VAR
dwCrc := dwSeed;
bValid := FALSE;
wDiag := 0;
IF (nLen >= 1) AND (nLen <= 256) THEN
    FOR i := 0 TO nLen - 1 DO
        dwCrc := dwCrc XOR BYTE_TO_DWORD(abyData[i]);
        FOR k := 0 TO 7 DO
            IF (dwCrc AND 16#00000001) <> 0 THEN
                dwCrc := SHR(dwCrc, 1) XOR 16#EDB88320;
            ELSE
                dwCrc := SHR(dwCrc, 1);
            END_IF
        END_FOR
    END_FOR
    FC_DL_CRC32 := dwCrc XOR 16#FFFFFFFF;
    bValid := TRUE;
ELSE
    wDiag := 16#0001;
    FC_DL_CRC32 := dwCrc;
END_IF
END_FUNCTION
