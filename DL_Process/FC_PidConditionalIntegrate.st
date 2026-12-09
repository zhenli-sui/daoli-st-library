(*==============================================================================
 * 组件名称 (Component)  : FC_PidConditionalIntegrate
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   条件积分（防饱和累加）；仅当输出已饱和且偏差仍在加剧饱和时冻结积分，偏差反向时立即恢复——比纯限幅更早退出饱和。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rErr           : REAL                   当前偏差
//   rIntTerm       : REAL                   当前积分项
//   rTsSec         : REAL                   采样周期 s
//   rKi            : REAL                   积分增益
//   rOutUnclamped  : REAL                   未限幅输出
//   rOutMin        : REAL                   输出下限
//   rOutMax        : REAL                   输出上限
// 计算口径 / formula: 饱和且偏差同向时停止积分；否则正常累加
// 调用示例 / usage:
//   REAL := FC_PidConditionalIntegrate(1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidConditionalIntegrate : REAL
VAR_INPUT
    rErr : REAL;   // 当前偏差
    rIntTerm : REAL;   // 当前积分项
    rTsSec : REAL;   // 采样周期 s
    rKi : REAL;   // 积分增益
    rOutUnclamped : REAL;   // 未限幅输出
    rOutMin : REAL;   // 输出下限
    rOutMax : REAL;   // 输出上限
END_VAR
VAR
    bSaturated : BOOL;
    bSameDir : BOOL;
END_VAR
    IF rTsSec <= 0.0 THEN
        FC_PidConditionalIntegrate := rIntTerm;
    ELSE
        bSaturated := (rOutUnclamped > rOutMax) OR (rOutUnclamped < rOutMin);
        bSameDir := ((rOutUnclamped > rOutMax) AND (rErr > 0.0))
                    OR ((rOutUnclamped < rOutMin) AND (rErr < 0.0));
        IF bSaturated AND bSameDir THEN
            FC_PidConditionalIntegrate := rIntTerm;
        ELSE
            FC_PidConditionalIntegrate := rIntTerm + rKi * rErr * rTsSec;
        END_IF;
    END_IF;
END_FUNCTION
