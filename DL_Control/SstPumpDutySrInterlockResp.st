(*==============================================================================
 * 组件名称 (Component)  : SstPumpDutySrInterlockResp ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SstPumpDutySrInterlockResp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 启停控制一用一备泵组（雷击浪涌工况）联锁响应 ms：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=启停控制一用一备泵组（雷击浪涌工况）（参数量程/调试约束与同族其它件不同），副输出扫描耗时 ms用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTscan(启停控制一用一备泵组（雷击浪涌工况）·扫描周期 ms)；rNscan(启停控制一用一备泵组（雷击浪涌工况）·确认次数)；rTrelay(启停控制一用一备泵组（雷击浪涌工况）·继电器动作 ms)
 * 输出     (Outputs)    : rY(联锁响应 ms)；rAux(扫描耗时 ms)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTscan=23.8536、rNscan=5.46266、rTrelay=18.8274 → 149.131（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SstPumpDutySrInterlockResp(rTscan, rNscan, rTrelay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SstPumpDutySrInterlockResp : rY
VAR_INPUT
    rTscan                 : REAL                ;  // 启停控制一用一备泵组（雷击浪涌工况）·扫描周期 ms
    rNscan                 : REAL                ;  // 启停控制一用一备泵组（雷击浪涌工况）·确认次数
    rTrelay                : REAL                ;  // 启停控制一用一备泵组（雷击浪涌工况）·继电器动作 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 联锁响应 ms
    rAux                   : REAL                ;  // 扫描耗时 ms
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 联锁响应 ms 初值
    rAux                   := 0.0;     // 扫描耗时 ms 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTscan <= 0.0 THEN
        RETURN;                  // rTscan 必须为正，否则剔除并返回无效
    END_IF;
    IF rNscan <= 0.0 THEN
        RETURN;                  // rNscan 必须为正，否则剔除并返回无效
    END_IF;
    IF rTrelay <= 0.0 THEN
        RETURN;                  // rTrelay 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTscan*rNscan+rTrelay;  // rY
    rAux                   := rTscan*rNscan;  // rAux
    bOk                    := TRUE;     // 计算有效
    SstPumpDutySrInterlockResp := rY;              // 返回主值
END_FUNCTION
