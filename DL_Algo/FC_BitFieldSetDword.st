(*==============================================================================
 * 组件名称 (Component)  : FC_BitFieldSetDword
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   写入 DWORD 位段；先清目标区再或入新值，参数越界时原样返回。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DWORD
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   dwDst          : DWORD                  目标值
//   dwFieldVal     : DWORD                  待写入位段值
//   iStartBit      : INT                    起始位
//   iWidth         : INT                    位宽 1..32
// 计算口径 / formula: FIELDSET = (dst AND NOT SHL(1,start)) OR SHL(field AND mask, start)；越界原样返回
// 调用示例 / usage:
//   rRet := FC_BitFieldSetDword(16#01, 16#01, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_BitFieldSetDword : DWORD
VAR_INPUT
    dwDst : DWORD;   // 目标值
    dwFieldVal : DWORD;   // 待写入位段值
    iStartBit : INT;   // 起始位
    iWidth : INT;   // 位宽 1..32
END_VAR
    IF (iWidth < 1) OR (iWidth > 32) OR (iStartBit < 0) OR (iStartBit + iWidth > 32) THEN
        FC_BitFieldSetDword := dwDst;
    ELSE
        FC_BitFieldSetDword := (dwDst AND NOT SHL(DWORD, iStartBit)) OR SHL(SHL(dwFieldVal, 31 - iWidth) AND DWORD, iStartBit);
    END_IF;
END_FUNCTION
