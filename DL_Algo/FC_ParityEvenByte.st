(*==============================================================================
 * 组件名称 (Component)  : FC_ParityEvenByte
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   判断 BYTE 是否为偶校验（1 的个数为偶数）；自足实现，不依赖 FC_PopCountByte。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   byVal          : BYTE                   源值
// 计算口径 / formula: PARITY_EVEN = (popcount MOD 2) = 0
// 调用示例 / usage:
//   bOk := FC_ParityEvenByte(16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ParityEvenByte : BOOL
VAR_INPUT
    byVal : BYTE;   // 源值
END_VAR
VAR
    i : INT;
    iCnt : INT;
END_VAR
    iCnt := 0;
    FOR i := 0 TO 7 DO
        IF (SHL(BYTE#16#1, i) AND byVal) <> BYTE#16#0 THEN
            iCnt := iCnt + 1;
        END_IF;
    END_FOR;
    FC_ParityEvenByte := (iCnt MOD 2) = 0;
END_FUNCTION
