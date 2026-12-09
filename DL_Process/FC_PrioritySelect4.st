(*==============================================================================
 * 组件名称 (Component)  : FC_PrioritySelect4
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   四请求优先级仲裁；数值越小优先级越高，优先级相同时取序号小者。无请求返回调用方指定的 ID。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aReqs          : ARRAY[0..3] OF BOOL    请求数组
//   aPriros        : ARRAY[0..3] OF INT     优先级数组（数值小者优先）
//   iNoReqId       : INT                    无请求时的返回 ID
// 计算口径 / formula: 遍历四路取优先级数值最小且有请求者；无请求返回 iNoReqId
// 调用示例 / usage:
//   INT := FC_PrioritySelect4(aReqs, aPriros, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PrioritySelect4 : INT
VAR_INPUT
    iNoReqId : INT;   // 无请求时的返回 ID
END_VAR
VAR_IN_OUT
    aReqs : ARRAY[0..3] OF BOOL;   // 请求数组
    aPriros : ARRAY[0..3] OF INT;   // 优先级数组（数值小者优先）
END_VAR
VAR
    iBest : INT;
    iBestPrio : INT;
    i : INT;
END_VAR
    iBest := iNoReqId;
    iBestPrio := 32767;
    FOR i := 0 TO 3 DO
        IF aReqs[i] AND (aPriros[i] < iBestPrio) THEN
            iBestPrio := aPriros[i];
            iBest := i;
        END_IF;
    END_FOR;
    FC_PrioritySelect4 := iBest;
END_FUNCTION
