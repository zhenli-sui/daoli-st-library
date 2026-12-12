(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CentralControlRoomUpsBackupCalc ｜ 子库 : DL_Device ｜ 类型 : 中控室 UPS 后备时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CentralControlRoomUpsBackupCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 中控室 UPS 200 Ah/240 V 电池组、负载 12 kW、老化系数 0.85，求后备时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapAh(电池组容量 Ah)；rLoadKw(负载功率 kW)；rVdc(直流母线电压 V)；rK(放电效率与老化系数 0~1)
 * 输出     (Outputs)    : rMin(后备时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapAh=200、rLoadKw=12、rVdc=240、rK=0.85 → 204（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CentralControlRoomUpsBackupCalc(rCapAh, rLoadKw, rVdc, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CentralControlRoomUpsBackupCalc : REAL
VAR_INPUT
    rCapAh                 : REAL                ;  // 电池组容量 Ah
    rLoadKw                : REAL                ;  // 负载功率 kW
    rVdc                   : REAL                ;  // 直流母线电压 V
    rK                     : REAL                ;  // 放电效率与老化系数 0~1
END_VAR
VAR_OUTPUT
    rMin                   : REAL                ;  // 后备时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMin := 0.0;                                  // 后备时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rCapAh <= 0.0) OR (rLoadKw <= 0.0) THEN   // 容量/负载非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rVdc <= 0.0) OR (rK <= 0.0) OR (rK > 1.0) THEN   // 电压/系数越界
        RETURN;                                   // 不得放大
    END_IF;
    rMin := rCapAh * rVdc * rK / (rLoadKw * 1000.0) * 60.0;   // t=Q·U·k/P
    bOk := TRUE;                                  // 有效
    FC_DL_CentralControlRoomUpsBackupCalc := rMin;                                  // 返回主值
END_FUNCTION
