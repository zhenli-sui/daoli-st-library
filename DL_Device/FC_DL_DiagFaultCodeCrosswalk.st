(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFaultCodeCrosswalk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·故障码字典
 * 功能 (Function)       :
 *   故障码跨厂商归一：同一物理故障在不同驱动/设备上码值不同，上层诊断树只认归一码。
 *   映射表按 (厂商, 原码) → 归一码 三元组写死在 CASE 里，不做模糊匹配。
 *   为什么不做“码值段映射”：不同厂商的码段含义无通用规律，按段猜会把通讯故障判成过流。
 *   未命中时返回 bMapped=FALSE 且归一码给 0，由上层记“未知故障”而不是猜一个最近的。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；IEC 61800-7（驱动故障码）、CIA 402 状态机故障位、各厂商手册故障码表
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 仅查表；nvendor 越界或 nCode<0 返回 FALSE；未命中 bMapped=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nVendor       : INT                      ｜ 厂商编号 1=A 2=B 3=C
// [IN  ] nCode         : INT                      ｜ 厂商原始故障码
// [OUT ] nCanon        : INT                      ｜ 归一故障码（0=未知）
// [OUT ] bMapped       : BOOL                     ｜ 已命中映射
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: canon = T[vendor][code]，未命中给 0
// 调用示例 / usage:
//   bOk := FC_DL_DiagFaultCodeCrosswalk(nVendor := 2, nCode := 31,
//            nCanon => nC, bMapped => bM, bOk => bV);
//   // B 厂码 31 = A 厂码 12 = 直流母线欠压 → 归一码 1001
// 扫描周期 / scan:  故障发生时调用一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagFaultCodeCrosswalk : BOOL
VAR_INPUT
    nVendor        : INT;
    nCode          : INT;
END_VAR
VAR_OUTPUT
    nCanon         : INT;
    bMapped        : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; nCanon := 0; bMapped := FALSE;
IF (nVendor < 1) OR (nVendor > 3) OR (nCode < 0) OR (nCode > 9999) THEN
    FC_DL_DiagFaultCodeCrosswalk := FALSE;
    RETURN;
END_IF;

CASE nVendor OF
    1:
        CASE nCode OF
            12: nCanon := 1001;
            13: nCanon := 1002;
            21: nCanon := 2001;
            22: nCanon := 2002;
            40: nCanon := 3001;
        ELSE
            nCanon := 0;
        END_CASE;
    2:
        CASE nCode OF
            31: nCanon := 1001;
            32: nCanon := 1002;
            45: nCanon := 2001;
            46: nCanon := 2002;
            77: nCanon := 3001;
        ELSE
            nCanon := 0;
        END_CASE;
    3:
        CASE nCode OF
            5:  nCanon := 1001;
            6:  nCanon := 1002;
            9:  nCanon := 2001;
            10: nCanon := 2002;
            18: nCanon := 3001;
        ELSE
            nCanon := 0;
        END_CASE;
    ELSE
        nCanon := 0;
END_CASE;

bMapped := (nCanon <> 0);
bOk := TRUE;
FC_DL_DiagFaultCodeCrosswalk := bOk;
END_FUNCTION
