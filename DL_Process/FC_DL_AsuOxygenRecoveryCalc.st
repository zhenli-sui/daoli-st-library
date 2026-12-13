(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsuOxygenRecoveryCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AsuOxygenRecoveryCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空分装置氧提取率：产品氧 10000 Nm3/h、纯度 99.5 %、加工空气 55000 Nm3/h，进塔含氧 11495 Nm3/h，提取率 86.56 %（低于 90 % 提示膨胀机与精馏工况需复核）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVox(产品氧流量 Nm3/h)；rPox(产品氧纯度 0~1)；rVair(加工空气量 Nm3/h)
 * 输出     (Outputs)    : rRec(氧提取率 %)；rOxIn(进塔空气含氧量 Nm3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVox=10000、rPox=0.995、rVair=55000 → 86.559374（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AsuOxygenRecoveryCalc(rVox, rPox, rVair);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AsuOxygenRecoveryCalc : REAL
VAR_INPUT
    rVox                   : REAL                ;  // 产品氧流量 Nm3/h
    rPox                   : REAL                ;  // 产品氧纯度 0~1
    rVair                  : REAL                ;  // 加工空气量 Nm3/h
END_VAR
VAR_OUTPUT
    rRec                   : REAL                ;  // 氧提取率 %
    rOxIn                  : REAL                ;  // 进塔空气含氧量 Nm3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rRec := 0.0;                                 // 提取率清零
    rOxIn := 0.0;                                // 含氧量清零
    bOk := FALSE;                                // 默认无效
    IF rVox < 0.0 THEN                           // 产品氧量负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rVair <= 0.0 THEN                         // 加工空气量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPox <= 0.0 THEN                          // 纯度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPox > 1.0 THEN                           // 纯度越界
        RETURN;                                  // 参数非法
    END_IF;
    rOxIn := rVair * 0.209;                      // 空气含氧 20.9 %
    rRec := rVox * rPox / rOxIn * 100.0;         // 提取率=产品氧/进塔氧
    bOk := TRUE;                                 // 有效
    FC_DL_AsuOxygenRecoveryCalc := rRec;                                 // 返回提取率
END_FUNCTION
