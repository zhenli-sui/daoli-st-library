(*==============================================================================
 * 组件名称 (Component)  : FC_RoundRobinNextIdx
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   轮询通道选择；件内回写上次选中通道。公平轮转避免低序号通道饿死。无请求返回 -1，长度越界返回 -1。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   iLastIdx       : INT                    上次选中通道（件内更新）
//   aReqs          : ARRAY[0..7] OF BOOL    请求数组
//   iLen           : INT                    通道数 1..8
// 计算口径 / formula: 从上次通道的下一位起绕圈找首个有请求者；无请求返回 -1
// 调用示例 / usage:
//   INT := FC_RoundRobinNextIdx(iLastIdx, aReqs, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_RoundRobinNextIdx : INT
VAR_INPUT
    iLen : INT;   // 通道数 1..8
END_VAR
VAR_IN_OUT
    iLastIdx : INT;   // 上次选中通道（件内更新）
    aReqs : ARRAY[0..7] OF BOOL;   // 请求数组
END_VAR
VAR
    iCand : INT;
    k : INT;
END_VAR
    FC_RoundRobinNextIdx := -1;
    IF (iLen < 1) OR (iLen > 8) THEN
        iLastIdx := -1;
    ELSE
        IF (iLastIdx < 0) OR (iLastIdx >= iLen) THEN
            iLastIdx := -1;
        END_IF;
        FOR k := 1 TO iLen DO
            iCand := (iLastIdx + k) MOD iLen;
            IF aReqs[iCand] THEN
                FC_RoundRobinNextIdx := iCand;
                iLastIdx := iCand;
                EXIT;
            END_IF;
        END_FOR;
    END_IF;
END_FUNCTION
