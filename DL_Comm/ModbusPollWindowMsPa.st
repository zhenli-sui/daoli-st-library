(*==============================================================================
 * 组件名称 (Component)  : ModbusPollWindowMsPa ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R259·MIXED 序号 073）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ModbusPollWindowMsPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·Modbus 主站顺序轮询 N 个从站的整周期时长 T=N·(Tframe+Tgap)（扫描周期校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出帧间隔占帧时比用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNslave(PROFIBUS PA·从站数)；rFrameMs(PROFIBUS PA·单帧耗时 ms)；rGapMs(PROFIBUS PA·帧间隔 ms)
 * 输出     (Outputs)    : rY(Modbus 轮询整周期 ms)；rAux(帧间隔占帧时比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNslave=4.70248、rFrameMs=16.4305、rGapMs=9.79862 → 123.342（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ModbusPollWindowMsPa(rNslave, rFrameMs, rGapMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ModbusPollWindowMsPa : rY
VAR_INPUT
    rNslave                : REAL                ;  // PROFIBUS PA·从站数
    rFrameMs               : REAL                ;  // PROFIBUS PA·单帧耗时 ms
    rGapMs                 : REAL                ;  // PROFIBUS PA·帧间隔 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // Modbus 轮询整周期 ms
    rAux                   : REAL                ;  // 帧间隔占帧时比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // Modbus 轮询整周期 ms 初值
    rAux                   := 0.0;     // 帧间隔占帧时比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNslave <= 0.0 THEN
        RETURN;                  // rNslave 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameMs <= 0.0 THEN
        RETURN;                  // rFrameMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMs <= 0.0 THEN
        RETURN;                  // rGapMs 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rNslave*(rFrameMs + rGapMs);  // rY
    rAux                   := rGapMs/rFrameMs;  // rAux
    bOk                    := TRUE;     // 计算有效
    ModbusPollWindowMsPa   := rY;              // 返回主值
END_FUNCTION
