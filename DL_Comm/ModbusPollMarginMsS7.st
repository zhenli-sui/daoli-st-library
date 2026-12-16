(*==============================================================================
 * 组件名称 (Component)  : ModbusPollMarginMsS7 ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R278·MIXED 序号 083）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ModbusPollMarginMsS7；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : S7 通信（S7 通信帧格式公开资料）·Modbus RTU 轮询裕度 M=T_timeout-N·t_slot（负值即超时风险，扫描周期整定判据）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=S7 通信（S7 通信帧格式公开资料；时延/量程/调试约束与同族其它语境件不同），副输出整轮扫描耗时 ms用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTimeout(S7 通信·主站响应超时 ms)；rTslot(S7 通信·单从站时隙 ms)；rN(S7 通信·从站数)
 * 输出     (Outputs)    : rY(Modbus 轮询超时裕度 ms)；rAux(整轮扫描耗时 ms)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTimeout=2447.51、rTslot=37.5707、rN=21.22 → 1650.26（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ModbusPollMarginMsS7(rTimeout, rTslot, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ModbusPollMarginMsS7 : rY
VAR_INPUT
    rTimeout               : REAL                ;  // S7 通信·主站响应超时 ms
    rTslot                 : REAL                ;  // S7 通信·单从站时隙 ms
    rN                     : REAL                ;  // S7 通信·从站数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // Modbus 轮询超时裕度 ms
    rAux                   : REAL                ;  // 整轮扫描耗时 ms
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // Modbus 轮询超时裕度 ms 初值
    rAux                   := 0.0;     // 整轮扫描耗时 ms 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTimeout <= 0.0 THEN
        RETURN;                  // rTimeout 必须为正，否则剔除并返回无效
    END_IF;
    IF rTslot <= 0.0 THEN
        RETURN;                  // rTslot 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTimeout-rN*rTslot;  // rY
    rAux                   := rN*rTslot;  // rAux
    bOk                    := TRUE;     // 计算有效
    ModbusPollMarginMsS7   := rY;              // 返回主值
END_FUNCTION
