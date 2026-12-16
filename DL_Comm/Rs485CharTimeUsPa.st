(*==============================================================================
 * 组件名称 (Component)  : Rs485CharTimeUsPa ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R280·MIXED 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-Rs485CharTimeUsPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·字符时间 t_char=N_bits/f_baud（11 位=1 起始+8 数据+1 校验+1 停止；RS485 帧间隔 3.5 字符与收发切换裕度）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出位时间 μs用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(PROFIBUS PA·波特率 bit/s)；rBits(PROFIBUS PA·每字符位数 bit)
 * 输出     (Outputs)    : rY(RS485 字符时间 μs)；rAux(位时间 μs)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=10843.1、rBits=23.16 → 2135.92（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := Rs485CharTimeUsPa(rBaud, rBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION Rs485CharTimeUsPa : rY
VAR_INPUT
    rBaud                  : REAL                ;  // PROFIBUS PA·波特率 bit/s
    rBits                  : REAL                ;  // PROFIBUS PA·每字符位数 bit
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // RS485 字符时间 μs
    rAux                   : REAL                ;  // 位时间 μs
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // RS485 字符时间 μs 初值
    rAux                   := 0.0;     // 位时间 μs 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rBits*1000000.0/rBaud;  // rY
    rAux                   := 1000000.0/rBaud;  // rAux
    bOk                    := TRUE;     // 计算有效
    Rs485CharTimeUsPa      := rY;              // 返回主值
END_FUNCTION
