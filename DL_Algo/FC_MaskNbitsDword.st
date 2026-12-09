(*==============================================================================
 * 组件名称 (Component)  : FC_MaskNbitsDword
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   生成低 iBits 位为 1 的掩码；负数与零返回 0，≥32 返回全 1。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DWORD
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   iBits          : INT                    位数 0..32
// 计算口径 / formula: MASK(n) = n<=0 ? 0 : (n>=32 ? 0xFFFFFFFF : 0xFFFFFFFF>>(32-n))
// 调用示例 / usage:
//   rRet := FC_MaskNbitsDword(1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_MaskNbitsDword : DWORD
VAR_INPUT
    iBits : INT;   // 位数 0..32
END_VAR
    IF iBits <= 0 THEN
        FC_MaskNbitsDword := DWORD#16#0;
    ELSIF iBits >= 32 THEN
        FC_MaskNbitsDword := DWORD#16#FFFFFFFF;
    ELSE
        FC_MaskNbitsDword := SHR(DWORD#16#FFFFFFFF, 32 - iBits);
    END_IF;
END_FUNCTION
