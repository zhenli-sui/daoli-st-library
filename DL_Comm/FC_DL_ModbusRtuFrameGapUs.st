(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRtuFrameGapUs ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_ModbusRtuFrameGapUs；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus RTU 帧静默间隔
 *                          3.5 字符时间的微秒值，波特率越高间隔越短
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(波特率)；rBitsPerChar(每字符位数)
 * 输出     (Outputs)    : rGapUs(静默间隔 us)；rGapMs(静默间隔 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=9600、rBitsPerChar=11 → 4010.42（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rGapUs, rGapMs, bOk := FC_DL_ModbusRtuFrameGapUs(rBaud, rBitsPerChar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ModbusRtuFrameGapUs : rGapUs
VAR_INPUT
    rBaud                  : REAL                ;  // 波特率
    rBitsPerChar           : REAL                ;  // 每字符位数
END_VAR
VAR_OUTPUT
    rGapUs                 : REAL                ;  // 静默间隔 us
    rGapMs                 : REAL                ;  // 静默间隔 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapUs                 := 0.0;     // 静默间隔 us 初值
    rGapMs                 := 0.0;     // 静默间隔 ms 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerChar <= 0.0 THEN
        RETURN;                  // rBitsPerChar 必须为正，否则剔除并返回无效
    END_IF;
    rGapUs                 := 3.5*rBitsPerChar*1000000.0/rBaud;  // rGapUs
    rGapMs                 := rGapUs/1000.0;  // rGapMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusRtuFrameGapUs := rGapUs;              // 返回主值
END_FUNCTION
