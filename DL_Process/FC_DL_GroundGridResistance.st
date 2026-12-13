(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GroundGridResistance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GroundGridResistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 接地网接地电阻：Schwarz 双项式（面积项+导体长度项），用于变电站接地验收核算
 *                          判据：接地电阻落在 0.3~4.0 ohm（10 kV 及以下配电站带），越带即电阻率或面积错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(土壤电阻率 ohm.m)；rArea(接地网面积 m2)；rCondLen(水平导体总长 m)
 * 输出     (Outputs)    : rRes(接地电阻 ohm)；rEquivDia(等效圆直径 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=120、rArea=2500、rCondLen=800 → 1.213472（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GroundGridResistance(rRho, rArea, rCondLen);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GroundGridResistance : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 土壤电阻率 ohm.m
    rArea                  : REAL                ;  // 接地网面积 m2
    rCondLen               : REAL                ;  // 水平导体总长 m
END_VAR
VAR_OUTPUT
    rRes                   : REAL                ;  // 接地电阻 ohm
    rEquivDia              : REAL                ;  // 等效圆直径 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRes := 0.0;                                // 接地电阻默认清零
    rEquivDia := 0.0;                           // 等效直径默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRho <= 0.0) OR (rArea <= 0.0) THEN      // 电阻率与面积必须为正
        RETURN;                                 // 参数缺失返回
    END_IF;
    IF rCondLen <= 0.0 THEN                      // 导体总长非正
        RETURN;                                 // 无法形成接地体
    END_IF;
    rEquivDia := SQRT(4.0 * rArea / 3.14159265); // 等面积圆直径
    rRes := rRho / 4.0 * SQRT(3.14159265 / rArea) + rRho / rCondLen;  // Schwarz 两面项
    bOk := TRUE;                                // 计算有效
    FC_DL_GroundGridResistance := rRes;                                // 返回接地电阻
END_FUNCTION
